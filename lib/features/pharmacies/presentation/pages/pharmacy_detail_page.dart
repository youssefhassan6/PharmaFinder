import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../shared/models/async_state.dart';
import '../../domain/entities/pharmacy.dart';
import '../../domain/entities/pharmacy_branch.dart';
import '../../domain/usecases/get_pharmacy_detail_use_case.dart';
import '../cubit/pharmacy_detail_cubit.dart';
import '../cubit/pharmacy_detail_state.dart';
import '../widgets/pharmacy_branch_card.dart';
import '../widgets/pharmacy_status_view.dart';

/// Detail page for a [Pharmacy] organization and its [PharmacyBranch] list.
class PharmacyDetailPage extends StatelessWidget {
  const PharmacyDetailPage({
    required this.pharmacyId,
    this.getPharmacyDetailUseCase,
    this.cubit,
    this.onBranchSelected,
    super.key,
  }) : assert(
         getPharmacyDetailUseCase != null || cubit != null,
         'Provide either getPharmacyDetailUseCase or cubit.',
       );

  final String pharmacyId;
  final GetPharmacyDetailUseCase? getPharmacyDetailUseCase;
  final PharmacyDetailCubit? cubit;
  final void Function(String pharmacyId, String branchId)? onBranchSelected;

  @override
  Widget build(BuildContext context) {
    if (cubit != null) {
      return BlocProvider<PharmacyDetailCubit>.value(
        value: cubit!,
        child: PharmacyDetailView(onBranchSelected: onBranchSelected),
      );
    }

    return BlocProvider<PharmacyDetailCubit>(
      key: ValueKey<String>(pharmacyId),
      create: (_) =>
          PharmacyDetailCubit(getPharmacyDetail: getPharmacyDetailUseCase!)
            ..load(pharmacyId),
      child: PharmacyDetailView(onBranchSelected: onBranchSelected),
    );
  }
}

/// Content view for [PharmacyDetailPage].
class PharmacyDetailView extends StatefulWidget {
  const PharmacyDetailView({this.onBranchSelected, super.key});

  final void Function(String pharmacyId, String branchId)? onBranchSelected;

  @override
  State<PharmacyDetailView> createState() => _PharmacyDetailViewState();
}

class _PharmacyDetailViewState extends State<PharmacyDetailView> {
  late final TextEditingController _branchFilterController;

  @override
  void initState() {
    super.initState();
    final initialQuery = context.read<PharmacyDetailCubit>().state.branchQuery;
    _branchFilterController = TextEditingController(text: initialQuery);
  }

  @override
  void dispose() {
    _branchFilterController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Pharmacy Details')),
      body: BlocConsumer<PharmacyDetailCubit, PharmacyDetailState>(
        listenWhen: (previous, current) =>
            previous.branchQuery != current.branchQuery,
        listener: (context, state) {
          if (_branchFilterController.text != state.branchQuery) {
            _branchFilterController.value = TextEditingValue(
              text: state.branchQuery,
              selection: TextSelection.collapsed(
                offset: state.branchQuery.length,
              ),
            );
          }
        },
        builder: (context, state) {
          return switch (state.status) {
            AsyncInitial<PharmacyDetail>() ||
            AsyncLoading<PharmacyDetail>() =>
              const PharmacyLoadingView(message: 'Loading pharmacy branches...'),
            AsyncFailure<PharmacyDetail>(:final failure) => PharmacyErrorView(
              failure: failure,
              onRetry: () => context.read<PharmacyDetailCubit>().refresh(),
            ),
            AsyncSuccess<PharmacyDetail>(:final data) => _buildSuccess(
              context,
              state,
              data,
            ),
          };
        },
      ),
    );
  }

  Widget _buildSuccess(
    BuildContext context,
    PharmacyDetailState state,
    PharmacyDetail detail,
  ) {
    final branches = state.filteredBranches;
    final hasActiveFilters =
        state.branchQuery.trim().isNotEmpty || state.activeBranchesOnly;

    return ResponsiveContentContainer(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          _PharmacyHeaderCard(pharmacy: detail.pharmacy),
          const SizedBox(height: 16),
          Wrap(
            spacing: 12,
            runSpacing: 12,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: <Widget>[
              ConstrainedBox(
                constraints: const BoxConstraints(minWidth: 220, maxWidth: 460),
                child: TextField(
                  controller: _branchFilterController,
                  onChanged: (value) => context
                      .read<PharmacyDetailCubit>()
                      .updateBranchQuery(value),
                  decoration: InputDecoration(
                    hintText: 'Filter branches by name or address',
                    prefixIcon: const Icon(Icons.search),
                    suffixIcon: state.branchQuery.isEmpty
                        ? null
                        : IconButton(
                            tooltip: 'Clear branch filter',
                            onPressed: () => context
                                .read<PharmacyDetailCubit>()
                                .updateBranchQuery(''),
                            icon: const Icon(Icons.clear),
                          ),
                  ),
                ),
              ),
              FilterChip(
                label: const Text('Active branches only'),
                selected: state.activeBranchesOnly,
                onSelected: (selected) => context
                    .read<PharmacyDetailCubit>()
                    .toggleActiveBranchesOnly(selected),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Text(
            'Branches (${branches.length})',
            style: Theme.of(context).textTheme.titleMedium,
          ),
          const SizedBox(height: 12),
          Expanded(
            child: branches.isEmpty
                ? PharmacyEmptyView(
                    icon: Icons.store_mall_directory_outlined,
                    title: 'No branches found',
                    message: hasActiveFilters
                        ? 'No branches match the current filter.'
                        : 'This pharmacy does not have any listed branches.',
                    actionLabel: hasActiveFilters ? 'Clear filters' : null,
                    onAction: hasActiveFilters
                        ? () {
                            final cubit = context.read<PharmacyDetailCubit>();
                            cubit.updateBranchQuery('');
                            cubit.toggleActiveBranchesOnly(false);
                          }
                        : null,
                  )
                : RefreshIndicator(
                    onRefresh: () =>
                        context.read<PharmacyDetailCubit>().refresh(),
                    child: ResponsiveCardGrid<PharmacyBranch>(
                      items: branches,
                      itemBuilder: (context, branch) => PharmacyBranchCard(
                        branch: branch,
                        onTap: widget.onBranchSelected == null
                            ? null
                            : () => widget.onBranchSelected!(
                                detail.pharmacy.id,
                                branch.id,
                              ),
                      ),
                    ),
                  ),
          ),
        ],
      ),
    );
  }
}

class _PharmacyHeaderCard extends StatelessWidget {
  const _PharmacyHeaderCard({required this.pharmacy});

  final Pharmacy pharmacy;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Expanded(
                  child: Text(
                    pharmacy.displayName,
                    style: theme.textTheme.headlineSmall,
                  ),
                ),
                const SizedBox(width: 8),
                Chip(
                  visualDensity: VisualDensity.compact,
                  label: Text(pharmacy.isActive ? 'Active' : 'Inactive'),
                ),
              ],
            ),
            if (pharmacy.description != null) ...<Widget>[
              const SizedBox(height: 8),
              Text(
                pharmacy.description!,
                style: theme.textTheme.bodyMedium?.copyWith(
                  color: theme.colorScheme.onSurfaceVariant,
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
