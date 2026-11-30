import 'package:campusfix/models/complaint_status.dart';
import 'package:campusfix/models/duplicate_detector.dart';
import 'package:flutter_test/flutter_test.dart';

import 'helpers/complaint_factory.dart';

void main() {
  final t0 = DateTime(2026, 11, 1, 9);

  test('flags two reports for the same place within 48 hours', () {
    final a = makeComplaint(id: 'CF2026AAAAAA', createdAt: t0);
    final b = makeComplaint(
        id: 'CF2026BBBBBB', createdAt: t0.add(const Duration(hours: 47)));

    final found = DuplicateDetector.findAll([a, b]);

    expect(found.keys, containsAll(['CF2026AAAAAA', 'CF2026BBBBBB']));
    expect(found['CF2026AAAAAA']!.single.id, 'CF2026BBBBBB');
  });

  test('ignores reports more than 48 hours apart', () {
    final a = makeComplaint(id: 'CF2026AAAAAA', createdAt: t0);
    final b = makeComplaint(
        id: 'CF2026BBBBBB', createdAt: t0.add(const Duration(hours: 49)));

    expect(DuplicateDetector.findAll([a, b]), isEmpty);
  });

  test('requires the same category, building and room', () {
    final base = makeComplaint(id: 'CF2026AAAAAA', createdAt: t0);
    final otherRoom = makeComplaint(id: 'CF2026BBBBBB', roomNumber: '13', createdAt: t0);
    final otherCategory = makeComplaint(id: 'CF2026CCCCCC', categoryId: 'water', createdAt: t0);
    final otherBuilding = makeComplaint(id: 'CF2026DDDDDD', building: 'Library', createdAt: t0);

    expect(DuplicateDetector.findAll([base, otherRoom, otherCategory, otherBuilding]), isEmpty);
  });

  test('ignores spacing and letter case in building and room', () {
    final a = makeComplaint(id: 'CF2026AAAAAA', building: 'Main Block', roomNumber: '12', createdAt: t0);
    final b = makeComplaint(id: 'CF2026BBBBBB', building: ' main  block ', roomNumber: ' 12 ', createdAt: t0);

    expect(DuplicateDetector.findAll([a, b]).length, 2);
  });

  test('closed complaints are not compared', () {
    final open = makeComplaint(id: 'CF2026AAAAAA', createdAt: t0);
    final resolved = makeComplaint(
        id: 'CF2026BBBBBB', status: ComplaintStatus.resolved, createdAt: t0);
    final rejected = makeComplaint(
        id: 'CF2026CCCCCC', status: ComplaintStatus.rejected, createdAt: t0);

    expect(DuplicateDetector.findAll([open, resolved, rejected]), isEmpty);
  });

  test('reports already combined into a main ticket are left out', () {
    final main = makeComplaint(id: 'CF2026AAAAAA', createdAt: t0);
    final child = makeComplaint(
        id: 'CF2026BBBBBB', parentComplaintId: 'CF2026AAAAAA', createdAt: t0);

    expect(DuplicateDetector.findAll([main, child]), isEmpty);
    expect(DuplicateDetector.candidatesFor(child, [main, child]), isEmpty);
  });
}
