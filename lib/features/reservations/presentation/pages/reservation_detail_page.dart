import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../shared/models/async_state.dart';
import '../../domain/entities/reservation.dart';
import '../../domain/usecases/get_reservation.dart';
import '../cubit/reservation_detail_cubit.dart';

class ReservationDetailPage extends StatelessWidget {
  const ReservationDetailPage({
    required this.reservationId,
    required this.getReservation,
    super.key,
  });

  final String reservationId;
  final GetReservation getReservation;

  @override
  Widget build(BuildContext context) {
    return BlocProvider(
      create: (_) =>
          ReservationDetailCubit(getReservation)..load(reservationId),
      child: const _ReservationDetailView(),
    );
  }
}

class _ReservationDetailView extends StatelessWidget {
  const _ReservationDetailView();

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Reservation details')),
      body: BlocBuilder<ReservationDetailCubit, AsyncState<Reservation>>(
        builder: (context, state) {
          if (state is AsyncLoading<Reservation> ||
              state is AsyncInitial<Reservation>) {
            return const Center(child: CircularProgressIndicator());
          }
          if (state is AsyncFailure<Reservation>) {
            return Center(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Text(state.failure.message, textAlign: TextAlign.center),
              ),
            );
          }
          final reservation = (state as AsyncSuccess<Reservation>).data;
          return Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 700),
              child: ListView(
                padding: const EdgeInsets.all(24),
                children: [
                  Text(
                    'Reservation ${reservation.id}',
                    style: Theme.of(context).textTheme.headlineSmall,
                  ),
                  const SizedBox(height: 20),
                  _DetailRow(label: 'Status', value: reservation.status.name),
                  _DetailRow(label: 'Medicine', value: reservation.medicineId),
                  _DetailRow(
                    label: 'Branch',
                    value: reservation.pharmacyBranchId,
                  ),
                  _DetailRow(
                    label: 'Requested quantity',
                    value: '${reservation.requestedQuantity}',
                  ),
                  _DetailRow(
                    label: 'Created',
                    value: reservation.createdAt.toLocal().toString(),
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }
}

class _DetailRow extends StatelessWidget {
  const _DetailRow({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 10),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(width: 160, child: Text(label)),
          Expanded(
            child: Text(
              value,
              style: const TextStyle(fontWeight: FontWeight.w600),
            ),
          ),
        ],
      ),
    );
  }
}
