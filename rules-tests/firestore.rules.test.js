// Security tests for firestore.rules, run against the Firestore emulator.
// From the project root:
//   cd rules-tests && npm install && cd ..
//   firebase emulators:exec --only firestore "npm --prefix rules-tests test"

const fs = require('fs');
const path = require('path');
const {
  initializeTestEnvironment,
  assertSucceeds,
  assertFails,
} = require('@firebase/rules-unit-testing');
const {
  doc,
  collection,
  getDoc,
  getDocs,
  setDoc,
  updateDoc,
  deleteDoc,
  query,
  where,
  writeBatch,
  serverTimestamp,
  arrayUnion,
} = require('firebase/firestore');

let testEnv;

const asUser = (uid, email) =>
  testEnv.authenticatedContext(uid, { email: email || `${uid}@test.edu` }).firestore();

const complaint = (overrides = {}) => ({
  studentId: 'student1',
  title: 'Broken light',
  description: '',
  categoryId: 'electricity',
  building: 'Main Block',
  roomNumber: '12',
  imageUrls: [],
  assignedDepartmentId: null,
  priority: 'Medium',
  status: 'Pending',
  createdAt: new Date(),
  ...overrides,
});

const entry = (complaintId, previous, next, by, remarks = 'Test change') => ({
  complaintId,
  previousStatus: previous,
  newStatus: next,
  updatedBy: by,
  remarks,
  timestamp: serverTimestamp(),
});

const userDoc = (role, extra = {}) => ({
  fullName: 'Test User',
  email: 'user@test.edu',
  registrationNumber: '2021-CS-001',
  role,
  departmentId: null,
  createdAt: new Date(),
  ...extra,
});

async function seed() {
  await testEnv.withSecurityRulesDisabled(async (context) => {
    const db = context.firestore();
    await setDoc(doc(db, 'users/admin1'), userDoc('admin'));
    await setDoc(doc(db, 'users/student1'), userDoc('student'));
    await setDoc(doc(db, 'users/student2'), userDoc('student'));
    await setDoc(doc(db, 'users/staffElec'), userDoc('staff', { departmentId: 'electrical' }));
    await setDoc(doc(db, 'users/staffIt'), userDoc('staff', { departmentId: 'it-services' }));

    for (const id of ['electrical', 'it-services', 'plumbing']) {
      await setDoc(doc(db, `departments/${id}`), { name: id });
    }
    await setDoc(doc(db, 'complaint_categories/electricity'), {
      name: 'Electricity', defaultDepartmentId: 'electrical', sortOrder: 1, isActive: true,
    });
    await setDoc(doc(db, 'complaint_categories/water'), {
      name: 'Water', defaultDepartmentId: 'plumbing', sortOrder: 2, isActive: true,
    });

    // Assigned to electrical, owned by student1.
    await setDoc(doc(db, 'complaints/CF2026AAAAAA'),
      complaint({ status: 'Assigned', assignedDepartmentId: 'electrical', priority: 'High' }));
    // Pending, owned by student2.
    await setDoc(doc(db, 'complaints/CF2026BBBBBB'), complaint({ studentId: 'student2' }));
    // In progress, electrical.
    await setDoc(doc(db, 'complaints/CF2026CCCCCC'),
      complaint({ status: 'In Progress', assignedDepartmentId: 'electrical' }));
    // Resolved, electrical, owned by student1.
    await setDoc(doc(db, 'complaints/CF2026DDDDDD'),
      complaint({ status: 'Resolved', assignedDepartmentId: 'electrical', resolutionImageUrls: ['u'] }));
    // Pending duplicates: same category as AAAAAA, and one in another category.
    await setDoc(doc(db, 'complaints/CF2026EEEEEE'), complaint({ studentId: 'student2' }));
    await setDoc(doc(db, 'complaints/CF2026FFFFFF'),
      complaint({ studentId: 'student2', categoryId: 'water' }));
  });
}

beforeAll(async () => {
  testEnv = await initializeTestEnvironment({
    projectId: 'campusfix-rules-test',
    firestore: {
      rules: fs.readFileSync(path.join(__dirname, '..', 'firestore.rules'), 'utf8'),
    },
  });
});

afterAll(async () => {
  await testEnv.cleanup();
});

beforeEach(async () => {
  await testEnv.clearFirestore();
  await seed();
});

describe('sign up and profiles', () => {
  const studentProfile = (email) => ({
    userId: 'newstudent',
    fullName: 'New Student',
    email,
    registrationNumber: '2021-CS-002',
    role: 'student',
    departmentId: null,
    createdAt: serverTimestamp(),
  });

  test('a student can create their own profile with a university email', async () => {
    const db = asUser('newstudent', 'new.student@test.edu');
    await assertSucceeds(setDoc(doc(db, 'users/newstudent'), studentProfile('new.student@test.edu')));
  });

  test('a non university email is rejected', async () => {
    const db = asUser('newstudent', 'x@gmail.com');
    await assertFails(setDoc(doc(db, 'users/newstudent'), studentProfile('x@gmail.com')));
  });

  test('a profile cannot claim a university email the account does not have', async () => {
    const db = asUser('newstudent', 'x@gmail.com');
    await assertFails(setDoc(doc(db, 'users/newstudent'), studentProfile('x@test.edu')));
  });

  test('self registration cannot create an admin or staff profile', async () => {
    const db = asUser('newstudent', 'new.student@test.edu');
    await assertFails(setDoc(doc(db, 'users/newstudent'),
      { ...studentProfile('new.student@test.edu'), role: 'admin' }));
    await assertFails(setDoc(doc(db, 'users/newstudent'),
      { ...studentProfile('new.student@test.edu'), role: 'staff', departmentId: 'electrical' }));
  });

  test('a user cannot change their own role', async () => {
    await assertFails(updateDoc(doc(asUser('student1'), 'users/student1'), { role: 'admin' }));
  });

  test('a user can save their notification token', async () => {
    await assertSucceeds(updateDoc(doc(asUser('student1'), 'users/student1'),
      { fcmTokens: arrayUnion('token-1') }));
  });

  test('a student cannot read another profile', async () => {
    await assertFails(getDoc(doc(asUser('student1'), 'users/student2')));
  });

  test('an admin can create a staff profile but not another admin', async () => {
    const db = asUser('admin1');
    const base = {
      userId: 'newstaff', fullName: 'New Staff', email: 'staff@test.edu',
      registrationNumber: '', departmentId: 'electrical', createdAt: serverTimestamp(),
    };
    await assertSucceeds(setDoc(doc(db, 'users/newstaff'), { ...base, role: 'staff' }));
    await assertFails(setDoc(doc(db, 'users/newadmin'), { ...base, userId: 'newadmin', role: 'admin' }));
  });
});

describe('student complaints', () => {
  const newComplaint = (overrides = {}) => ({
    complaintId: 'CF2026ZZZZZZ',
    studentId: 'student1',
    title: 'Fan not working',
    description: '',
    categoryId: 'electricity',
    building: 'Main Block',
    roomNumber: '14',
    imageUrls: [],
    assignedDepartmentId: null,
    priority: 'Medium',
    status: 'Pending',
    createdAt: serverTimestamp(),
    ...overrides,
  });

  test('a student reads their own complaint but not another student\'s', async () => {
    const db = asUser('student1');
    await assertSucceeds(getDoc(doc(db, 'complaints/CF2026AAAAAA')));
    await assertFails(getDoc(doc(db, 'complaints/CF2026BBBBBB')));
  });

  test('a student can list only their own complaints', async () => {
    const db = asUser('student1');
    await assertSucceeds(getDocs(query(collection(db, 'complaints'), where('studentId', '==', 'student1'))));
    await assertFails(getDocs(collection(db, 'complaints')));
  });

  test('a student creates a pending complaint with its first timeline entry', async () => {
    const db = asUser('student1');
    const batch = writeBatch(db);
    batch.set(doc(db, 'complaints/CF2026ZZZZZZ'), newComplaint());
    batch.set(doc(collection(db, 'complaint_status_history')),
      entry('CF2026ZZZZZZ', '', 'Pending', 'student1', 'Complaint submitted'));
    await assertSucceeds(batch.commit());
  });

  test('a complaint cannot be created resolved, for someone else, or with a priority', async () => {
    const db = asUser('student1');
    await assertFails(setDoc(doc(db, 'complaints/CF2026ZZZZZZ'), newComplaint({ status: 'Resolved' })));
    await assertFails(setDoc(doc(db, 'complaints/CF2026ZZZZZZ'), newComplaint({ studentId: 'student2' })));
    await assertFails(setDoc(doc(db, 'complaints/CF2026ZZZZZZ'), newComplaint({ priority: 'Critical' })));
  });

  test('a student cannot edit or delete a complaint', async () => {
    const db = asUser('student1');
    await assertFails(updateDoc(doc(db, 'complaints/CF2026AAAAAA'), { title: 'Changed' }));
    await assertFails(deleteDoc(doc(db, 'complaints/CF2026AAAAAA')));
  });
});

describe('admin review', () => {
  test('an admin moves a complaint to Under Review with a history entry', async () => {
    const db = asUser('admin1');
    const batch = writeBatch(db);
    batch.update(doc(db, 'complaints/CF2026BBBBBB'), { status: 'Under Review' });
    batch.set(doc(collection(db, 'complaint_status_history')),
      entry('CF2026BBBBBB', 'Pending', 'Under Review', 'admin1'));
    await assertSucceeds(batch.commit());
  });

  test('an admin cannot skip steps (Pending straight to Assigned)', async () => {
    const db = asUser('admin1');
    await assertFails(updateDoc(doc(db, 'complaints/CF2026BBBBBB'),
      { status: 'Assigned', assignedDepartmentId: 'electrical' }));
  });

  test('an admin cannot change a closed complaint', async () => {
    const db = asUser('admin1');
    await assertFails(updateDoc(doc(db, 'complaints/CF2026DDDDDD'), { priority: 'Low' }));
  });

  test('an admin cannot change other fields such as the owner', async () => {
    const db = asUser('admin1');
    await assertFails(updateDoc(doc(db, 'complaints/CF2026BBBBBB'), { studentId: 'student1' }));
  });
});

describe('staff work', () => {
  test('staff read complaints of their own department only', async () => {
    await assertSucceeds(getDoc(doc(asUser('staffElec'), 'complaints/CF2026AAAAAA')));
    await assertFails(getDoc(doc(asUser('staffIt'), 'complaints/CF2026AAAAAA')));
  });

  test('staff accept work on their own department\'s complaint', async () => {
    const db = asUser('staffElec');
    const batch = writeBatch(db);
    batch.update(doc(db, 'complaints/CF2026AAAAAA'), { status: 'In Progress' });
    batch.set(doc(collection(db, 'complaint_status_history')),
      entry('CF2026AAAAAA', 'Assigned', 'In Progress', 'staffElec', 'Work accepted.'));
    await assertSucceeds(batch.commit());
  });

  test('staff of another department cannot update it', async () => {
    const db = asUser('staffIt');
    await assertFails(updateDoc(doc(db, 'complaints/CF2026AAAAAA'), { status: 'In Progress' }));
  });

  const resolveBatch = (db, fields) => {
    const batch = writeBatch(db);
    batch.update(doc(db, 'complaints/CF2026CCCCCC'), { status: 'Resolved', ...fields });
    batch.set(doc(collection(db, 'complaint_status_history')),
      entry('CF2026CCCCCC', 'In Progress', 'Resolved', 'staffElec'));
    return batch.commit();
  };

  test('staff can resolve without completion photos', async () => {
    await assertSucceeds(resolveBatch(asUser('staffElec'), {}));
  });

  test('staff can resolve with up to 3 completion photos', async () => {
    await assertSucceeds(resolveBatch(asUser('staffElec'),
      { resolutionImageUrls: ['https://example.com/1.jpg'] }));
  });

  test('more than 3 completion photos are rejected', async () => {
    await assertFails(resolveBatch(asUser('staffElec'), {
      resolutionImageUrls: ['a', 'b', 'c', 'd'].map((n) => `https://example.com/${n}.jpg`),
    }));
  });

  test('staff cannot change priority or department', async () => {
    const db = asUser('staffElec');
    await assertFails(updateDoc(doc(db, 'complaints/CF2026CCCCCC'), { priority: 'Critical' }));
    await assertFails(updateDoc(doc(db, 'complaints/CF2026CCCCCC'), { assignedDepartmentId: 'it-services' }));
  });
});

describe('feedback and recheck', () => {
  const feedback = (overrides = {}) => ({
    feedbackId: 'CF2026DDDDDD',
    complaintId: 'CF2026DDDDDD',
    studentId: 'student1',
    rating: 4,
    message: 'Fixed well',
    createdAt: serverTimestamp(),
    ...overrides,
  });

  test('the owner rates a resolved complaint once', async () => {
    const db = asUser('student1');
    await assertSucceeds(setDoc(doc(db, 'feedback/CF2026DDDDDD'), feedback()));
    await assertFails(setDoc(doc(db, 'feedback/CF2026DDDDDD'), feedback({ rating: 5 })));
  });

  test('ratings outside 1 to 5 are rejected', async () => {
    const db = asUser('student1');
    await assertFails(setDoc(doc(db, 'feedback/CF2026DDDDDD'), feedback({ rating: 7 })));
    await assertFails(setDoc(doc(db, 'feedback/CF2026DDDDDD'), feedback({ rating: 0 })));
  });

  test('a student cannot rate someone else\'s complaint or an unresolved one', async () => {
    await assertFails(setDoc(doc(asUser('student2'), 'feedback/CF2026DDDDDD'),
      feedback({ studentId: 'student2' })));
    await assertFails(setDoc(doc(asUser('student1'), 'feedback/CF2026AAAAAA'),
      feedback({ feedbackId: 'CF2026AAAAAA', complaintId: 'CF2026AAAAAA' })));
  });

  test('the owner can request one recheck, not two', async () => {
    const db = asUser('student1');
    const request = (count) => {
      const batch = writeBatch(db);
      batch.update(doc(db, 'complaints/CF2026DDDDDD'), { status: 'Under Review', recheckCount: count });
      batch.set(doc(collection(db, 'complaint_status_history')),
        entry('CF2026DDDDDD', 'Resolved', 'Under Review', 'student1', 'Recheck requested: still broken'));
      return batch.commit();
    };
    await assertFails(request(2));
    await assertSucceeds(request(1));
  });

  test('a recheck is refused after the complaint was rated', async () => {
    await testEnv.withSecurityRulesDisabled(async (context) => {
      await setDoc(doc(context.firestore(), 'feedback/CF2026DDDDDD'),
        { complaintId: 'CF2026DDDDDD', studentId: 'student1', rating: 5, message: '', createdAt: new Date() });
    });
    const db = asUser('student1');
    const batch = writeBatch(db);
    batch.update(doc(db, 'complaints/CF2026DDDDDD'), { status: 'Under Review', recheckCount: 1 });
    batch.set(doc(collection(db, 'complaint_status_history')),
      entry('CF2026DDDDDD', 'Resolved', 'Under Review', 'student1', 'Recheck requested: still broken'));
    await assertFails(batch.commit());
  });

  test('staff cannot read feedback', async () => {
    await testEnv.withSecurityRulesDisabled(async (context) => {
      await setDoc(doc(context.firestore(), 'feedback/CF2026DDDDDD'),
        { complaintId: 'CF2026DDDDDD', studentId: 'student1', rating: 5, message: '', createdAt: new Date() });
    });
    await assertFails(getDoc(doc(asUser('staffElec'), 'feedback/CF2026DDDDDD')));
  });
});

describe('duplicate linking', () => {
  const link = (db, childId, extra = {}) => {
    const batch = writeBatch(db);
    batch.update(doc(db, `complaints/${childId}`), {
      parentComplaintId: 'CF2026AAAAAA',
      status: 'Assigned',
      priority: 'High',
      assignedDepartmentId: 'electrical',
      ...extra,
    });
    batch.update(doc(db, 'complaints/CF2026AAAAAA'), { linkedComplaintIds: arrayUnion(childId) });
    batch.set(doc(collection(db, 'complaint_status_history')),
      entry(childId, 'Pending', 'Assigned', 'admin1', 'Combined with ticket CF2026AAAAAA'));
    return batch.commit();
  };

  test('an admin combines a duplicate into a main ticket of the same category', async () => {
    await assertSucceeds(link(asUser('admin1'), 'CF2026EEEEEE'));
  });

  test('tickets of different categories cannot be combined', async () => {
    await assertFails(link(asUser('admin1'), 'CF2026FFFFFF'));
  });

  test('a student cannot link complaints', async () => {
    await assertFails(link(asUser('student2'), 'CF2026EEEEEE'));
  });
});

describe('reference data', () => {
  test('students read categories but cannot change them', async () => {
    const db = asUser('student1');
    await assertSucceeds(getDoc(doc(db, 'complaint_categories/electricity')));
    await assertFails(updateDoc(doc(db, 'complaint_categories/electricity'), { name: 'Hacked' }));
  });

  test('an admin saves valid categories and cannot delete them', async () => {
    const db = asUser('admin1');
    const category = { name: 'Labs', defaultDepartmentId: 'electrical', sortOrder: 3, isActive: true };
    await assertSucceeds(setDoc(doc(db, 'complaint_categories/labs'), category));
    await assertFails(setDoc(doc(db, 'complaint_categories/bad'), { ...category, name: 'A' }));
    await assertFails(setDoc(doc(db, 'complaint_categories/bad'), { ...category, defaultDepartmentId: 'missing' }));
    await assertFails(deleteDoc(doc(db, 'complaint_categories/labs')));
  });
});
