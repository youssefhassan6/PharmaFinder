import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/error/result.dart' as core_error;
import '../../../../shared/models/async_state.dart';
import '../../domain/entities/reservation.dart';
import '../../domain/usecases/cancel_reservation.dart';
import '../../domain/usecases/list_my_reservations.dart';
import '../cubit/reservation_list_cubit.dart';

class ReservationsPage extends StatelessWidget {
  const ReservationsPage({
    required this.listReservations,
    required this.cancelReservation,
    this.onOpenReservation,
    super.key,
  });

  final ListMyReservations listReservations;
  final CancelReservation cancelReservation;
  final ValueChanged<String>? onOpenReservation;

  @override
  Widget build(BuildContext context) {
    return BlocProvider(
      create: (_) => ReservationListCubit(
        listReservations: listReservations,
        cancelReservation: cancelReservation,
      )..load(),
      child: _ReservationsView(onOpenReservation: onOpenReservation),
    );
  }
}

class _ReservationsView extends StatelessWidget {
  const _ReservationsView({this.onOpenReservation});

  final ValueChanged<String>? onOpenReservation;

  @override
  Widget build(BuildContext context) {
    return BlocListener<ReservationListCubit, ReservationListState>(
      listenWhen: (previous, current) =>
          previous.actionFailure != current.actionFailure &&
          current.actionFailure != null,
      listener: (context, state) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text(state.actionFailure!.message)));
      },
      child: Scaffold(
        appBar: AppBar(title: const Text('My reservations')),
        body: LayoutBuilder(
          builder: (context, constraints) {
            final horizontalPadding = constraints.maxWidth >= 700 ? 32.0 : 16.0;
            return Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 760),
                child: Padding(
                  padding: EdgeInsets.symmetric(horizontal: horizontalPadding),
                  child:
                      BlocBuilder<ReservationListCubit, ReservationListState>(
                        builder: (context, state) => _Content(
                          state: state,
                          onRetry: context.read<ReservationListCubit>().load,
                          onRefresh: () =>
                              context.read<ReservationListCubit>().load(),
                          onCancel: context.read<ReservationListCubit>().cancel,
                          onOpenReservation: onOpenReservation,
                        ),
                      ),
                ),
              ),
            );
          },
        ),
      ),
    );
  }
}

class _Content extends StatelessWidget {
  const _Content({
    required this.state,
    required this.onRetry,
    required this.onRefresh,
    required this.onCancel,
    required this.onOpenReservation,
  });

  final ReservationListState state;
  final VoidCallback onRetry;
  final Future<void> Function() onRefresh;
  final ValueChanged<String> onCancel;
  final ValueChanged<String>? onOpenReservation;

  @override
  Widget build(BuildContext context) {
    final content = state.content;
    if (content is AsyncLoading<core_error.Page<Reservation>> ||
        content is AsyncInitial<core_error.Page<Reservation>>) {
      return const Center(child: CircularProgressIndicator());
    }
    if (content is AsyncFailure<core_error.Page<Reservation>>) {
      return _ErrorState(message: content.failure.message, onRetry: onRetry);
    }
    final page = (content as AsyncSuccess<core_error.Page<Reservation>>).data;
    if (page.items.isEmpty) return const _EmptyState();
    return RefreshIndicator(
      onRefresh: onRefresh,
      child: ListView.separated(
        padding: const EdgeInsets.symmetric(vertical: 20),
        physics: const AlwaysScrollableScrollPhysics(),
        itemCount: page.items.length,
        separatorBuilder: (context, index) => const SizedBox(height: 12),
        itemBuilder: (context, index) {
          final reservation = page.items[index];
          return _ReservationCard(
            reservation: reservation,
            isCancelling: state.cancellingReservationId == reservation.id,
            onCancel: () => _confirmCancel(context, reservation, onCancel),
            onTap: onOpenReservation == null
                ? null
                : () => onOpenReservation!(reservation.id),
          );
        },
      ),
    );
  }

  Future<void> _confirmCancel(
    BuildContext context,
    Reservation reservation,
    ValueChanged<String> onCancel,
  ) async {
    final shouldCancel = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Cancel reservation?'),
        content: const Text(
          'This asks the pharmacy to cancel this reservation.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: const Text('Keep'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(context).pop(true),
            child: const Text('Cancel reservation'),
          ),
        ],
      ),
    );
    if (shouldCancel == true) onCancel(reservation.id);
  }
}

class _ReservationCard extends StatelessWidget {
  const _ReservationCard({
    required this.reservation,
    required this.isCancelling,
    required this.onCancel,
    this.onTap,
  });

  final Reservation reservation;
  final bool isCancelling;
  final VoidCallback onCancel;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final canCancel =
        reservation.status == ReservationStatus.pending ||
        reservation.status == ReservationStatus.confirmed;
    final card = Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    'Medicine ${reservation.medicineId}',
                    style: Theme.of(context).textTheme.titleMedium,
                  ),
                ),
                _StatusChip(status: reservation.status),
              ],
            ),
            const SizedBox(height: 8),
            Text('Branch ${reservation.pharmacyBranchId}'),
            Text('Quantity: ${reservation.requestedQuantity}'),
            Text(
              'Created ${MaterialLocalizations.of(context).formatMediumDate(reservation.createdAt.toLocal())}',
            ),
            if (canCancel) ...[
              const SizedBox(height: 12),
              Align(
                alignment: AlignmentDirectional.centerEnd,
                child: OutlinedButton.icon(
                  onPressed: isCancelling ? null : onCancel,
                  icon: isCancelling
                      ? const SizedBox.square(
                          dimension: 16,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                      : const Icon(Icons.close),
                  label: Text(isCancelling ? 'Cancelling…' : 'Cancel'),
                ),
              ),
            ],
          ],
        ),
      ),
    );
    if (onTap == null) return card;
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(12),
      child: card,
    );
  }
}

class _StatusChip extends StatelessWidget {
  const _StatusChip({required this.status});

  final ReservationStatus status;

  @override
  Widget build(BuildContext context) {
    final label = status.name[0].toUpperCase() + status.name.substring(1);
    return Chip(label: Text(label), visualDensity: VisualDensity.compact);
  }
}

class _EmptyState extends StatelessWidget {
  const _EmptyState();

  @override
  Widget build(BuildContext context) {
    return const Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(Icons.event_busy, size: 56),
          SizedBox(height: 12),
          Text('No reservations yet'),
          SizedBox(height: 4),
          Text('Your medicine reservations will appear here.'),
        ],
      ),
    );
  }
}

class _ErrorState extends StatelessWidget {
  const _ErrorState({required this.message, required this.onRetry});

  final String message;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          const Icon(Icons.error_outline, size: 56),
          const SizedBox(height: 12),
          Text(message, textAlign: TextAlign.center),
          const SizedBox(height: 12),
          FilledButton(onPressed: onRetry, child: const Text('Try again')),
        ],
      ),
    );
  }
}
