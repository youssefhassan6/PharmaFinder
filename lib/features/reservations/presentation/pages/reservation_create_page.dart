import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../shared/models/async_state.dart';
import '../../domain/entities/reservation.dart';
import '../../domain/usecases/create_reservation.dart';
import '../cubit/reservation_create_cubit.dart';

class ReservationCreatePage extends StatefulWidget {
  const ReservationCreatePage({
    required this.medicineId,
    required this.pharmacyBranchId,
    required this.createReservation,
    this.initialQuantity = 1,
    this.idempotencyKey,
    this.onCreated,
    super.key,
  });

  final String medicineId;
  final String pharmacyBranchId;
  final int initialQuantity;
  final String? idempotencyKey;
  final CreateReservation createReservation;
  final ValueChanged<Reservation>? onCreated;

  @override
  State<ReservationCreatePage> createState() => _ReservationCreatePageState();
}

class _ReservationCreatePageState extends State<ReservationCreatePage> {
  late final TextEditingController _quantityController;
  final _formKey = GlobalKey<FormState>();

  @override
  void initState() {
    super.initState();
    _quantityController = TextEditingController(
      text: '${widget.initialQuantity}',
    );
  }

  @override
  void dispose() {
    _quantityController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return BlocProvider(
      create: (_) => ReservationCreateCubit(widget.createReservation),
      child: BlocListener<ReservationCreateCubit, AsyncState<Reservation>>(
        listener: (context, state) {
          if (state is AsyncSuccess<Reservation>) {
            widget.onCreated?.call(state.data);
          }
        },
        child: Scaffold(
          appBar: AppBar(title: const Text('New reservation')),
          body: LayoutBuilder(
            builder: (context, constraints) => Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 640),
                child: Padding(
                  padding: EdgeInsets.symmetric(
                    horizontal: constraints.maxWidth >= 600 ? 32 : 16,
                    vertical: 24,
                  ),
                  child: _Form(
                    formKey: _formKey,
                    quantityController: _quantityController,
                    medicineId: widget.medicineId,
                    branchId: widget.pharmacyBranchId,
                    idempotencyKey: widget.idempotencyKey,
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _Form extends StatelessWidget {
  const _Form({
    required this.formKey,
    required this.quantityController,
    required this.medicineId,
    required this.branchId,
    this.idempotencyKey,
  });

  final GlobalKey<FormState> formKey;
  final TextEditingController quantityController;
  final String medicineId;
  final String branchId;
  final String? idempotencyKey;

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<ReservationCreateCubit, AsyncState<Reservation>>(
      builder: (context, state) {
        final isLoading = state is AsyncLoading<Reservation>;
        final success = state is AsyncSuccess<Reservation> ? state.data : null;
        final failure = state is AsyncFailure<Reservation>
            ? state.failure
            : null;
        return Form(
          key: formKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                'Reserve medicine',
                style: Theme.of(context).textTheme.headlineSmall,
              ),
              const SizedBox(height: 8),
              Text('Medicine: $medicineId'),
              Text('Pickup branch: $branchId'),
              const SizedBox(height: 24),
              TextFormField(
                controller: quantityController,
                enabled: !isLoading,
                decoration: const InputDecoration(
                  labelText: 'Requested quantity',
                  border: OutlineInputBorder(),
                ),
                keyboardType: TextInputType.number,
                validator: (value) {
                  final quantity = int.tryParse(value ?? '');
                  if (quantity == null || quantity <= 0) {
                    return 'Enter a positive quantity';
                  }
                  return null;
                },
              ),
              const SizedBox(height: 16),
              if (failure != null) ...[
                Text(
                  failure.message,
                  style: TextStyle(color: Theme.of(context).colorScheme.error),
                ),
                const SizedBox(height: 12),
              ],
              if (success != null)
                Card(
                  child: ListTile(
                    leading: const Icon(Icons.check_circle_outline),
                    title: const Text('Reservation submitted'),
                    subtitle: Text('Status: ${success.status.name}'),
                  ),
                )
              else
                FilledButton.icon(
                  onPressed: isLoading
                      ? null
                      : () {
                          if (!formKey.currentState!.validate()) return;
                          context.read<ReservationCreateCubit>().submitFields(
                            medicineId: medicineId,
                            pharmacyBranchId: branchId,
                            requestedQuantity: int.parse(
                              quantityController.text,
                            ),
                            idempotencyKey: idempotencyKey,
                          );
                        },
                  icon: isLoading
                      ? const SizedBox.square(
                          dimension: 18,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                      : const Icon(Icons.event_available),
                  label: Text(isLoading ? 'Submitting…' : 'Submit reservation'),
                ),
            ],
          ),
        );
      },
    );
  }
}
