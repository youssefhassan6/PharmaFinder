import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pharma_finder/core/error/failure.dart';
import 'package:pharma_finder/features/reservations/data/datasources/mock_reservation_data_source.dart';
import 'package:pharma_finder/features/reservations/data/repositories/mock_reservation_repository.dart';
import 'package:pharma_finder/features/reservations/domain/usecases/cancel_reservation.dart';
import 'package:pharma_finder/features/reservations/domain/usecases/create_reservation.dart';
import 'package:pharma_finder/features/reservations/domain/usecases/list_my_reservations.dart';
import 'package:pharma_finder/features/reservations/presentation/pages/reservation_create_page.dart';
import 'package:pharma_finder/features/reservations/presentation/pages/reservations_page.dart';

void main() {
  testWidgets('reservations page renders loaded demo reservations', (
    tester,
  ) async {
    final repository = MockReservationRepository();
    await tester.pumpWidget(
      MaterialApp(
        home: ReservationsPage(
          listReservations: ListMyReservations(repository),
          cancelReservation: CancelReservation(repository),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('My reservations'), findsOneWidget);
    expect(find.text('Medicine medicine-1'), findsWidgets);
    expect(find.text('Pending'), findsOneWidget);
  });

  testWidgets('reservations page renders empty state', (tester) async {
    final repository = MockReservationRepository(
      dataSource: MockReservationDataSource(reservations: const []),
    );
    await tester.pumpWidget(
      MaterialApp(
        home: ReservationsPage(
          listReservations: ListMyReservations(repository),
          cancelReservation: CancelReservation(repository),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('No reservations yet'), findsOneWidget);
  });

  testWidgets('create page renders a repository error', (tester) async {
    final repository = MockReservationRepository(
      dataSource: MockReservationDataSource(
        createFailure: const Failure('Creation is unavailable.'),
      ),
    );
    await tester.pumpWidget(
      MaterialApp(
        home: ReservationCreatePage(
          medicineId: 'medicine-1',
          pharmacyBranchId: 'branch-1',
          createReservation: CreateReservation(repository),
        ),
      ),
    );

    await tester.tap(find.text('Submit reservation'));
    await tester.pumpAndSettle();

    expect(find.text('Creation is unavailable.'), findsOneWidget);
  });
}
