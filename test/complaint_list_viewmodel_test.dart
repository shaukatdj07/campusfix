import 'dart:async';

import 'package:campusfix/data/repositories/complaint_repository.dart';
import 'package:campusfix/models/complaint.dart';
import 'package:campusfix/models/complaint_status.dart';
import 'package:campusfix/viewmodels/complaint_list_viewmodel.dart';
import 'package:flutter_test/flutter_test.dart';

import 'helpers/complaint_factory.dart';

void main() {
  late StreamController<List<Complaint>> controller;
  late ComplaintListViewModel vm;

  setUp(() {
    controller = StreamController<List<Complaint>>();
    vm = ComplaintListViewModel.withSource(() => controller.stream)..start();
  });

  tearDown(() async {
    vm.dispose();
    await controller.close();
  });

  Future<void> emit(List<Complaint> list) async {
    controller.add(list);
    await pumpEventQueue();
  }

  test('starts loading, then loaded when data arrives', () async {
    expect(vm.status, DashboardStatus.loading);
    await emit([makeComplaint()]);
    expect(vm.status, DashboardStatus.loaded);
    expect(vm.total, 1);
  });

  test('reports a stream error with its message', () async {
    controller.addError(const ComplaintException('No internet connection.'));
    await pumpEventQueue();

    expect(vm.status, DashboardStatus.error);
    expect(vm.errorMessage, 'No internet connection.');
  });

  test('counts complaints per status', () async {
    await emit([
      makeComplaint(id: 'CF2026AAAAAA'),
      makeComplaint(id: 'CF2026BBBBBB'),
      makeComplaint(id: 'CF2026CCCCCC', status: ComplaintStatus.resolved),
    ]);

    expect(vm.statusCounts[ComplaintStatus.pending], 2);
    expect(vm.statusCounts[ComplaintStatus.resolved], 1);
    expect(vm.statusCounts[ComplaintStatus.rejected], 0);
  });

  test('a status filter narrows the list and selecting it again clears it', () async {
    await emit([
      makeComplaint(id: 'CF2026AAAAAA'),
      makeComplaint(id: 'CF2026BBBBBB', status: ComplaintStatus.resolved),
    ]);

    vm.setStatusFilter(ComplaintStatus.resolved);
    expect(vm.filtered.map((c) => c.id), ['CF2026BBBBBB']);
    expect(vm.hasActiveFilter, isTrue);

    vm.setStatusFilter(ComplaintStatus.resolved);
    expect(vm.filtered.length, 2);
    expect(vm.hasActiveFilter, isFalse);
  });

  test('search matches title, ticket id, building and room', () async {
    await emit([
      makeComplaint(id: 'CF2026AAAAAA', title: 'Leaking tap', roomNumber: '7'),
      makeComplaint(id: 'CF2026BBBBBB', title: 'Broken fan', building: 'Library'),
    ]);

    vm.setQuery('leak');
    expect(vm.filtered.map((c) => c.id), ['CF2026AAAAAA']);
    vm.setQuery('bbbbbb');
    expect(vm.filtered.map((c) => c.id), ['CF2026BBBBBB']);
    vm.setQuery('library');
    expect(vm.filtered.map((c) => c.id), ['CF2026BBBBBB']);
    vm.setQuery('nothing matches this');
    expect(vm.filtered, isEmpty);
  });

  test('the dashboard preview shows 5 recent items unless filtering', () async {
    await emit([
      for (var i = 0; i < 7; i++) makeComplaint(id: 'CF2026A00000$i'),
    ]);

    expect(vm.visible.length, 5);
    vm.setQuery('CF2026');
    expect(vm.visible.length, 7);
  });

  test('clearFilters resets search and status', () async {
    await emit([makeComplaint()]);
    vm.setQuery('x');
    vm.setStatusFilter(ComplaintStatus.pending);

    vm.clearFilters();

    expect(vm.hasActiveFilter, isFalse);
  });
}
