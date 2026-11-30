import 'dart:convert';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:sqflite/sqflite.dart';

import '../../models/complaint_draft.dart';
import '../local/local_database.dart';
import 'draft_repository.dart';

class SqliteDraftRepository implements DraftRepository {
  SqliteDraftRepository(this._localDatabase);

  static const String _table = LocalDatabase.draftsTable;

  final LocalDatabase _localDatabase;

  @override
  Future<List<ComplaintDraft>> getDrafts(String studentId) async {
    try {
      final db = await _localDatabase.database;
      final rows = await db.query(
        _table,
        where: 'student_id = ?',
        whereArgs: [studentId],
        orderBy: 'updated_at DESC',
      );

      final drafts = <ComplaintDraft>[];
      for (final row in rows) {
        try {
          final json = jsonDecode(row['payload'] as String);
          final draft = ComplaintDraft.fromJson(
            id: row['id'] as int,
            studentId: studentId,
            updatedAt:
                DateTime.fromMillisecondsSinceEpoch(row['updated_at'] as int),
            json: json as Map<String, dynamic>,
          );
          drafts.add(draft.copyWith(
            imagePaths:
                draft.imagePaths.where((p) => File(p).existsSync()).toList(),
          ));
        } catch (e) {
          // A damaged row is skipped instead of breaking the whole list.
          debugPrint('Skipping unreadable draft ${row['id']}: $e');
        }
      }
      return drafts;
    } on DatabaseException catch (e) {
      debugPrint('Loading drafts failed: $e');
      throw const DraftException('Could not load your drafts.');
    }
  }

  @override
  Future<ComplaintDraft> saveDraft(ComplaintDraft draft) async {
    try {
      final db = await _localDatabase.database;
      final now = DateTime.now();

      // The row id names the photo folder, so insert first when it is new.
      final id = draft.id ??
          await db.insert(_table, {
            'student_id': draft.studentId,
            'payload': '{}',
            'updated_at': now.millisecondsSinceEpoch,
          });

      final storedPaths = await _persistImages(id, draft.imagePaths);
      final saved =
          draft.copyWith(id: id, imagePaths: storedPaths, updatedAt: now);

      await db.update(
        _table,
        {
          'payload': jsonEncode(saved.toJson()),
          'updated_at': now.millisecondsSinceEpoch,
        },
        where: 'id = ? AND student_id = ?',
        whereArgs: [id, draft.studentId],
      );
      return saved;
    } on DatabaseException catch (e) {
      debugPrint('Saving draft failed: $e');
      throw const DraftException('Could not save the draft on this device.');
    } on FileSystemException catch (e) {
      debugPrint('Saving draft photos failed: $e');
      throw const DraftException(
          'Could not save the photos for this draft. Free some storage and try again.');
    }
  }

  @override
  Future<void> deleteDraft(int id, {required String studentId}) async {
    try {
      final db = await _localDatabase.database;
      await db.delete(
        _table,
        where: 'id = ? AND student_id = ?',
        whereArgs: [id, studentId],
      );
      final dir = await _imagesDir(id);
      if (await dir.exists()) await dir.delete(recursive: true);
    } on DatabaseException catch (e) {
      debugPrint('Deleting draft failed: $e');
      throw const DraftException('Could not delete the draft.');
    } on FileSystemException catch (e) {
      // The row is gone; leftover photos are not worth failing the delete.
      debugPrint('Deleting draft photos failed: $e');
    }
  }

  Future<Directory> _imagesDir(int draftId) async {
    final docs = await getApplicationDocumentsDirectory();
    return Directory(p.join(docs.path, 'draft_images', '$draftId'));
  }

  /// Copies new photos into the draft's folder and removes files that are no
  /// longer part of the draft. Returns the stored paths in order.
  Future<List<String>> _persistImages(int draftId, List<String> paths) async {
    final dir = await _imagesDir(draftId);
    await dir.create(recursive: true);

    final kept = <String>[];
    for (var i = 0; i < paths.length; i++) {
      final source = paths[i];
      if (p.isWithin(dir.path, source)) {
        kept.add(source);
        continue;
      }
      final ext = p.extension(source);
      final target = p.join(
        dir.path,
        '${DateTime.now().microsecondsSinceEpoch}_$i${ext.isEmpty ? '.jpg' : ext}',
      );
      await File(source).copy(target);
      kept.add(target);
    }

    final existing = await dir.list().toList();
    for (final entity in existing) {
      if (entity is File && !kept.contains(entity.path)) {
        await entity.delete();
      }
    }
    return kept;
  }
}
