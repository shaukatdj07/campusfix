// CampusFix push notifications.
//
// Every status change, note, assignment and new complaint already writes a
// document to complaint_status_history. This function reads each new entry and
// decides who to notify:
//   - the student who owns the complaint (when someone else updated it)
//   - all admins, through the "admins" topic (new complaint, recheck request)
//   - the department's staff, through the "dept_<id>" topic (assignment)
//
// Deploying functions needs the Blaze (pay as you go) plan. The app works
// without this function; it just receives no push messages.

const { onDocumentCreated } = require('firebase-functions/v2/firestore');
const { initializeApp } = require('firebase-admin/app');
const { getFirestore, FieldValue } = require('firebase-admin/firestore');
const { getMessaging } = require('firebase-admin/messaging');

initializeApp();

// Use the same location as your Firestore database.
const REGION = 'us-central1';

const STALE_TOKEN_CODES = [
  'messaging/registration-token-not-registered',
  'messaging/invalid-registration-token',
];

function truncate(text, max) {
  const value = String(text || '').trim();
  return value.length > max ? `${value.slice(0, max - 1)}...` : value;
}

async function sendToTopic(topic, notification, data) {
  await getMessaging().send({
    topic,
    notification,
    data,
    android: { priority: 'high' },
  });
}

async function sendToUser(userId, notification, data) {
  const userRef = getFirestore().collection('users').doc(userId);
  const snap = await userRef.get();
  const tokens = (snap.exists && snap.data().fcmTokens) || [];
  if (tokens.length === 0) return;

  const result = await getMessaging().sendEachForMulticast({
    tokens,
    notification,
    data,
    android: { priority: 'high' },
  });

  // Drop tokens that are no longer valid.
  const stale = [];
  result.responses.forEach((response, index) => {
    const code = response.error && response.error.code;
    if (!response.success && STALE_TOKEN_CODES.includes(code)) {
      stale.push(tokens[index]);
    }
  });
  if (stale.length > 0) {
    await userRef.update({ fcmTokens: FieldValue.arrayRemove(...stale) });
  }
}

exports.notifyOnStatusHistory = onDocumentCreated(
  { document: 'complaint_status_history/{historyId}', region: REGION },
  async (event) => {
    const entry = event.data && event.data.data();
    if (!entry || !entry.complaintId) return;

    const complaintSnap = await getFirestore()
      .collection('complaints')
      .doc(entry.complaintId)
      .get();
    if (!complaintSnap.exists) return;

    const complaint = complaintSnap.data();
    const complaintId = entry.complaintId;
    const jobs = [];

    const isCreation = entry.previousStatus === '';
    const byOwner = entry.updatedBy === complaint.studentId;
    const isRecheck =
      entry.previousStatus === 'Resolved' &&
      entry.newStatus === 'Under Review' &&
      byOwner;

    // Admins: a new complaint, or a recheck request.
    if (isCreation) {
      jobs.push(
        sendToTopic(
          'admins',
          { title: 'New complaint', body: truncate(complaint.title, 100) },
          { complaintId, type: 'new_complaint' }
        )
      );
    } else if (isRecheck) {
      jobs.push(
        sendToTopic(
          'admins',
          {
            title: 'Recheck requested',
            body: `${complaintId}: ${truncate(entry.remarks, 100)}`,
          },
          { complaintId, type: 'recheck_requested' }
        )
      );
    }

    // The student: changes made by someone else.
    if (!isCreation && !byOwner) {
      const changed = entry.previousStatus !== entry.newStatus;
      const body = changed
        ? `Status changed to ${entry.newStatus}. ${truncate(entry.remarks, 100)}`
        : truncate(entry.remarks, 140);
      jobs.push(
        sendToUser(
          complaint.studentId,
          { title: `Update on ${complaintId}`, body: body.trim() },
          { complaintId, type: 'status_update' }
        )
      );
    }

    // Department staff: newly assigned or rerouted. Combined duplicate reports
    // are not announced again.
    const isAssignment =
      entry.newStatus === 'Assigned' && entry.previousStatus !== 'Assigned';
    const isReroute =
      entry.newStatus === 'Assigned' &&
      entry.previousStatus === 'Assigned' &&
      String(entry.remarks).startsWith('Rerouted');
    if (
      (isAssignment || isReroute) &&
      complaint.assignedDepartmentId &&
      !complaint.parentComplaintId &&
      !byOwner
    ) {
      jobs.push(
        sendToTopic(
          `dept_${complaint.assignedDepartmentId}`,
          {
            title: 'New assignment',
            body: `${complaintId}: ${truncate(complaint.title, 100)}`,
          },
          { complaintId, type: 'assignment' }
        )
      );
    }

    await Promise.allSettled(jobs);
  }
);
