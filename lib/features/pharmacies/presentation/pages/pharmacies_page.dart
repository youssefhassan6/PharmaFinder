import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../shared/models/async_state.dart';
import '../../domain/entities/pharmacy.dart';
import '../../domain/usecases/list_pharmacies_use_case.dart';
import '../cubit/pharmacy_list_cubit.dart';
import '../cubit/pharmacy_list_state.dart';
import '../widgets/pharmacy_card.dart';
import '../widgets/pharmacy_status_view.dart';

/// Public directory page for browsing pharmacy organizations.
class PharmaciesPage extends StatelessWidget {
  const PharmaciesPage({
    this.listPharmaciesUseCase,
    this.cubit,
    this.initialFilterText,
    this.initialActiveOnly = false,
    this.onPharmacySelected,
    this.onOpenNearbyAvailability,
    super.key,
  }) : assert(
         listPharmaciesUseCase != null || cubit != null,
         'Provide either listPharmaciesUseCase or cubit.',
       );

  final ListPharmaciesUseCase? listPharmaciesUseCase;
  final PharmacyListCubit? cubit;
  final String? initialFilterText;
  final bool initialActiveOnly;
  final void Function(String pharmacyId)? onPharmacySelected;
  final VoidCallback? onOpenNearbyAvailability;

  @override
  Widget build(BuildContext context) {
    if (cubit != null) {
      return BlocProvider<PharmacyListCubit>.value(
        value: cubit!,
        child: PharmaciesView(
          onPharmacySelected: onPharmacySelected,
          onOpenNearbyAvailability: onOpenNearbyAvailability,
        ),
      );
    }

    return BlocProvider<PharmacyListCubit>(
      create: (_) => PharmacyListCubit(listPharmacies: listPharmaciesUseCase!)
        ..loadPharmacies(
          searchQuery: initialFilterText,
          activeOnly: initialActiveOnly,
        ),
      child: PharmaciesView(
        onPharmacySelected: onPharmacySelected,
        onOpenNearbyAvailability: onOpenNearbyAvailability,
      ),
    );
  }
}

/// Content view for [PharmaciesPage], expecting an ancestor [PharmacyListCubit].
class PharmaciesView extends StatefulWidget {
  const PharmaciesView({
    this.onPharmacySelected,
    this.onOpenNearbyAvailability,
    super.key,
  });

  final void Function(String pharmacyId)? onPharmacySelected;
  final VoidCallback? onOpenNearbyAvailability;

  @override
  State<PharmaciesView> createState() => _PharmaciesViewState();
}

class _PharmaciesViewState extends State<PharmaciesView> {
  late final TextEditingController _searchController;

  @override
  void initState() {
    super.initState();
    final initialQuery = context.read<PharmacyListCubit>().state.searchQuery;
    _searchController = TextEditingController(text: initialQuery);
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Pharmacies'),
        actions: <Widget>[
          if (widget.onOpenNearbyAvailability != null)
            TextButton.icon(
              onPressed: widget.onOpenNearbyAvailability,
              icon: const Icon(Icons.near_me_outlined),
              label: const Text('Nearby'),
            ),
        ],
      ),
      body: BlocConsumer<PharmacyListCubit, PharmacyListState>(
        listenWhen: (previous, current) =>
            previous.searchQuery != current.searchQuery,
        listener: (context, state) {
          if (_searchController.text != state.searchQuery) {
            _searchController.value = TextEditingValue(
              text: state.searchQuery,
              selection: TextSelection.collapsed(
                offset: state.searchQuery.length,
              ),
            );
          }
        },
        builder: (context, state) {
          return ResponsiveContentContainer(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: <Widget>[
                _PharmacySearchToolbar(
                  controller: _searchController,
                  activeOnly: state.activeOnly,
                  onSearchChanged: (value) =>
                      context.read<PharmacyListCubit>().updateSearchQuery(value),
                  onClearSearch: () =>
                      context.read<PharmacyListCubit>().updateSearchQuery(''),
                  onActiveOnlyChanged: (selected) =>
                      context.read<PharmacyListCubit>().toggleActiveOnly(selected),
                ),
                const SizedBox(height: 16),
                Expanded(child: _buildBody(context, state)),
              ],
            ),
          );
        },
      ),
    );
  }

  Widget _buildBody(BuildContext context, PharmacyListState state) {
    return switch (state.status) {
      AsyncInitial<List<Pharmacy>>() ||
      AsyncLoading<List<Pharmacy>>() =>
        const PharmacyLoadingView(message: 'Loading pharmacies...'),
      AsyncFailure<List<Pharmacy>>(:final failure) => PharmacyErrorView(
        failure: failure,
        onRetry: () => context.read<PharmacyListCubit>().refresh(),
      ),
      AsyncSuccess<List<Pharmacy>>(:final data) when data.isEmpty =>
        PharmacyEmptyView(
          title: 'No pharmacies found',
          message: state.searchQuery.trim().isNotEmpty || state.activeOnly
              ? 'No pharmacies match your current search or filter.'
              : 'There are currently no pharmacies available to display.',
          actionLabel: state.searchQuery.trim().isNotEmpty || state.activeOnly
              ? 'Clear filters'
              : null,
          onAction: state.searchQuery.trim().isNotEmpty || state.activeOnly
              ? () => context.read<PharmacyListCubit>().loadPharmacies(
                  searchQuery: '',
                  activeOnly: false,
                )
              : null,
        ),
      AsyncSuccess<List<Pharmacy>>(:final data) => RefreshIndicator(
        onRefresh: () => context.read<PharmacyListCubit>().refresh(),
        child: ResponsiveCardGrid<Pharmacy>(
          items: data,
          itemBuilder: (context, pharmacy) => PharmacyCard(
            pharmacy: pharmacy,
            onTap: widget.onPharmacySelected == null
                ? null
                : () => widget.onPharmacySelected!(pharmacy.id),
          ),
        ),
      ),
    };
  }
}

class _PharmacySearchToolbar extends StatelessWidget {
  const _PharmacySearchToolbar({
    required this.controller,
    required this.activeOnly,
    required this.onSearchChanged,
    required this.onClearSearch,
    required this.onActiveOnlyChanged,
  });

  final TextEditingController controller;
  final bool activeOnly;
  final ValueChanged<String> onSearchChanged;
  final VoidCallback onClearSearch;
  final ValueChanged<bool> onActiveOnlyChanged;

  @override
  Widget build(BuildContext context) {
    return Wrap(
      spacing: 12,
      runSpacing: 12,
      crossAxisAlignment: WrapCrossAlignment.center,
      children: <Widget>[
        ConstrainedBox(
          constraints: const BoxConstraints(minWidth: 220, maxWidth: 480),
          child: TextField(
            controller: controller,
            onChanged: onSearchChanged,
            textInputAction: TextInputAction.search,
            decoration: InputDecoration(
              hintText: 'Search pharmacies by name',
              prefixIcon: const Icon(Icons.search),
              suffixIcon: controller.text.isEmpty
                  ? null
                  : IconButton(
                      tooltip: 'Clear search',
                      onPressed: onClearSearch,
                      icon: const Icon(Icons.clear),
                    ),
            ),
          ),
        ),
        FilterChip(
          label: const Text('Active only'),
          selected: activeOnly,
          onSelected: onActiveOnlyChanged,
        ),
      ],
    );
  }
}
