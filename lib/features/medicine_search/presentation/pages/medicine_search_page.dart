import 'dart:async';

import 'package:flutter/material.dart' hide Page;
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/error/failure.dart';
import '../../../../core/error/result.dart';
import '../../../../shared/models/async_state.dart';
import '../../domain/entities/medicine.dart';
import '../cubit/medicine_search_cubit.dart';
import '../cubit/medicine_search_state.dart';
import '../widgets/medicine_card.dart';

/// Medicine catalog search screen.
///
/// The screen expects a [MedicineSearchCubit] to be provided above it. The
/// composition root owns Cubit creation so the page never reads a backend,
/// data source, or dependency-injection container directly.
class MedicineSearchPage extends StatefulWidget {
  const MedicineSearchPage({
    super.key,
    this.initialQuery,
    this.onMedicineSelected,
  });

  /// Optional route query text (for example `?query=paracetamol`).
  final String? initialQuery;

  /// Optional integration hook for a medicine detail screen owned elsewhere.
  ///
  /// The search feature deliberately does not invent a detail route contract.
  final ValueChanged<Medicine>? onMedicineSelected;

  @override
  State<MedicineSearchPage> createState() => _MedicineSearchPageState();
}

class _MedicineSearchPageState extends State<MedicineSearchPage> {
  late final TextEditingController _searchController;
  late final ScrollController _scrollController;

  @override
  void initState() {
    super.initState();
    _searchController = TextEditingController(text: widget.initialQuery ?? '');
    _scrollController = ScrollController()..addListener(_handleScroll);

    // `read` does not register a dependency, so it is safe in initState.
    unawaited(
      context.read<MedicineSearchCubit>().search(widget.initialQuery ?? ''),
    );
  }

  @override
  void dispose() {
    _scrollController
      ..removeListener(_handleScroll)
      ..dispose();
    _searchController.dispose();
    super.dispose();
  }

  void _handleScroll() {
    if (!mounted || !_scrollController.hasClients) return;

    final position = _scrollController.position;
    if (!position.hasContentDimensions || position.extentAfter > 320) return;

    final cubit = context.read<MedicineSearchCubit>();
    if (cubit.state.canLoadMore) {
      unawaited(cubit.loadMore());
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Medicine search')),
      body: SafeArea(
        child: LayoutBuilder(
          builder: (context, constraints) {
            final isCompact = constraints.maxWidth < 600;
            final horizontalPadding = isCompact ? 16.0 : 24.0;
            final maxContentWidth = constraints.maxWidth >= 1000
                ? 920.0
                : 720.0;

            return Align(
              alignment: Alignment.topCenter,
              child: ConstrainedBox(
                constraints: BoxConstraints(maxWidth: maxContentWidth),
                child: Padding(
                  padding: EdgeInsets.fromLTRB(
                    horizontalPadding,
                    isCompact ? 12 : 20,
                    horizontalPadding,
                    0,
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: <Widget>[
                      _SearchHeader(
                        controller: _searchController,
                        isCompact: isCompact,
                      ),
                      SizedBox(height: isCompact ? 12 : 20),
                      Expanded(
                        child:
                            BlocBuilder<
                              MedicineSearchCubit,
                              MedicineSearchState
                            >(
                              builder: (context, state) {
                                return _ResultsBody(
                                  state: state,
                                  scrollController: _scrollController,
                                  onMedicineSelected: widget.onMedicineSelected,
                                  onClearQuery: () {
                                    _searchController.clear();
                                    unawaited(
                                      context
                                          .read<MedicineSearchCubit>()
                                          .clear(),
                                    );
                                  },
                                );
                              },
                            ),
                      ),
                    ],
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

class _SearchHeader extends StatelessWidget {
  const _SearchHeader({required this.controller, required this.isCompact});

  final TextEditingController controller;
  final bool isCompact;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final cubit = context.read<MedicineSearchCubit>();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        Text(
          'Find your medicine',
          style: (isCompact
              ? theme.textTheme.titleLarge
              : theme.textTheme.headlineSmall),
        ),
        const SizedBox(height: 4),
        Text(
          'Search the demo catalog by brand or generic name.',
          style: theme.textTheme.bodyMedium?.copyWith(
            color: theme.colorScheme.onSurfaceVariant,
          ),
        ),
        const SizedBox(height: 12),
        ValueListenableBuilder<TextEditingValue>(
          valueListenable: controller,
          builder: (context, value, _) {
            return TextField(
              key: const Key('medicine-search-field'),
              controller: controller,
              textInputAction: TextInputAction.search,
              autocorrect: false,
              onChanged: cubit.queryChanged,
              onSubmitted: (text) {
                FocusScope.of(context).unfocus();
                unawaited(cubit.search(text));
              },
              onTapOutside: (_) => FocusScope.of(context).unfocus(),
              decoration: InputDecoration(
                hintText: 'Try “paracetamol” or a brand name',
                prefixIcon: const Icon(Icons.search),
                suffixIcon: value.text.isEmpty
                    ? null
                    : IconButton(
                        key: const Key('medicine-search-clear'),
                        tooltip: 'Clear search',
                        icon: const Icon(Icons.close),
                        onPressed: () {
                          controller.clear();
                          unawaited(cubit.clear());
                        },
                      ),
              ),
            );
          },
        ),
      ],
    );
  }
}

class _ResultsBody extends StatelessWidget {
  const _ResultsBody({
    required this.state,
    required this.scrollController,
    required this.onMedicineSelected,
    required this.onClearQuery,
  });

  final MedicineSearchState state;
  final ScrollController scrollController;
  final ValueChanged<Medicine>? onMedicineSelected;
  final VoidCallback onClearQuery;

  @override
  Widget build(BuildContext context) {
    final results = state.results;

    if (results is AsyncLoading<Page<Medicine>>) {
      return const _LoadingState();
    }

    if (results is AsyncFailure<Page<Medicine>>) {
      return _ErrorState(
        failure: results.failure,
        onRetry: () => unawaited(context.read<MedicineSearchCubit>().retry()),
      );
    }

    if (results is AsyncSuccess<Page<Medicine>>) {
      if (state.isEmpty) {
        return _EmptyState(state: state, onClearQuery: onClearQuery);
      }
      return _MedicineResultsList(
        state: state,
        scrollController: scrollController,
        onMedicineSelected: onMedicineSelected,
      );
    }

    return const _InitialState();
  }
}

class _MedicineResultsList extends StatelessWidget {
  const _MedicineResultsList({
    required this.state,
    required this.scrollController,
    required this.onMedicineSelected,
  });

  final MedicineSearchState state;
  final ScrollController scrollController;
  final ValueChanged<Medicine>? onMedicineSelected;

  @override
  Widget build(BuildContext context) {
    return ListView.separated(
      key: const Key('medicine-search-results'),
      controller: scrollController,
      keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
      padding: const EdgeInsets.only(bottom: 24),
      itemCount: state.medicines.length + 1,
      separatorBuilder: (context, index) => const SizedBox(height: 12),
      itemBuilder: (context, index) {
        if (index == state.medicines.length) {
          return _ResultsFooter(state: state);
        }

        final medicine = state.medicines[index];
        return MedicineCard(
          key: ValueKey<String>('medicine-search-card-${medicine.id}'),
          medicine: medicine,
          onTap: onMedicineSelected == null
              ? null
              : () => onMedicineSelected!(medicine),
        );
      },
    );
  }
}

class _ResultsFooter extends StatelessWidget {
  const _ResultsFooter({required this.state});

  final MedicineSearchState state;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    if (state.isLoadingMore) {
      return const Padding(
        key: Key('medicine-search-loading-more'),
        padding: EdgeInsets.symmetric(vertical: 20),
        child: Center(
          child: SizedBox(
            width: 24,
            height: 24,
            child: CircularProgressIndicator(strokeWidth: 2),
          ),
        ),
      );
    }

    final loadMoreFailure = state.loadMoreFailure;
    if (loadMoreFailure != null) {
      return Container(
        key: const Key('medicine-search-load-more-error'),
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: theme.colorScheme.errorContainer,
          borderRadius: BorderRadius.circular(12),
        ),
        child: Row(
          children: <Widget>[
            Icon(
              Icons.error_outline,
              color: theme.colorScheme.onErrorContainer,
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Text(
                loadMoreFailure.message,
                style: theme.textTheme.bodySmall?.copyWith(
                  color: theme.colorScheme.onErrorContainer,
                ),
              ),
            ),
            TextButton(
              key: const Key('medicine-search-load-more-retry'),
              onPressed: () {
                unawaited(context.read<MedicineSearchCubit>().loadMore());
              },
              child: const Text('Retry'),
            ),
          ],
        ),
      );
    }

    if (state.nextCursor != null) {
      return Center(
        child: FilledButton.tonalIcon(
          key: const Key('medicine-search-load-more'),
          onPressed: () {
            unawaited(context.read<MedicineSearchCubit>().loadMore());
          },
          icon: const Icon(Icons.expand_more),
          label: const Text('Load more'),
        ),
      );
    }

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 16),
      child: Center(
        child: Text(
          'All matching medicines are shown.',
          style: theme.textTheme.bodySmall?.copyWith(
            color: theme.colorScheme.onSurfaceVariant,
          ),
        ),
      ),
    );
  }
}

class _LoadingState extends StatelessWidget {
  const _LoadingState();

  @override
  Widget build(BuildContext context) {
    return Center(
      key: const Key('medicine-search-loading'),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          const CircularProgressIndicator(),
          const SizedBox(height: 16),
          Text(
            'Searching medicines…',
            style: Theme.of(context).textTheme.bodyMedium,
          ),
        ],
      ),
    );
  }
}

class _InitialState extends StatelessWidget {
  const _InitialState();

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return _CenteredMessage(
      key: const Key('medicine-search-initial'),
      icon: Icons.manage_search,
      title: 'Search medicines',
      message: 'Start typing a brand or generic name to browse the catalog.',
      titleStyle: theme.textTheme.titleMedium,
    );
  }
}

class _EmptyState extends StatelessWidget {
  const _EmptyState({required this.state, required this.onClearQuery});

  final MedicineSearchState state;
  final VoidCallback onClearQuery;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final cubit = context.read<MedicineSearchCubit>();

    return _CenteredMessage(
      key: const Key('medicine-search-empty'),
      icon: Icons.search_off,
      title: state.hasQuery ? 'No medicines found' : 'The catalog is empty',
      message: state.hasQuery
          ? 'Nothing matched “${state.query}”. Try another spelling, the generic name, or a brand name.'
          : 'No medicines are available in the demo catalog right now.',
      titleStyle: theme.textTheme.titleMedium,
      action: state.hasQuery
          ? OutlinedButton.icon(
              key: const Key('medicine-search-empty-clear'),
              onPressed: onClearQuery,
              icon: const Icon(Icons.close),
              label: const Text('Clear search'),
            )
          : FilledButton.tonalIcon(
              key: const Key('medicine-search-empty-retry'),
              onPressed: () => unawaited(cubit.retry()),
              icon: const Icon(Icons.refresh),
              label: const Text('Try again'),
            ),
    );
  }
}

class _ErrorState extends StatelessWidget {
  const _ErrorState({required this.failure, required this.onRetry});

  final Failure failure;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return _CenteredMessage(
      key: const Key('medicine-search-error'),
      icon: Icons.error_outline,
      title: 'We could not search medicines',
      message: failure.message,
      titleStyle: theme.textTheme.titleMedium,
      action: FilledButton.icon(
        key: const Key('medicine-search-retry'),
        onPressed: onRetry,
        icon: const Icon(Icons.refresh),
        label: const Text('Try again'),
      ),
    );
  }
}

class _CenteredMessage extends StatelessWidget {
  const _CenteredMessage({
    super.key,
    required this.icon,
    required this.title,
    required this.message,
    required this.titleStyle,
    this.action,
  });

  final IconData icon;
  final String title;
  final String message;
  final TextStyle? titleStyle;
  final Widget? action;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: <Widget>[
            Icon(icon, size: 48, color: theme.colorScheme.onSurfaceVariant),
            const SizedBox(height: 12),
            Text(title, style: titleStyle, textAlign: TextAlign.center),
            const SizedBox(height: 6),
            ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 420),
              child: Text(
                message,
                textAlign: TextAlign.center,
                style: theme.textTheme.bodyMedium?.copyWith(
                  color: theme.colorScheme.onSurfaceVariant,
                ),
              ),
            ),
            if (action != null) ...<Widget>[
              const SizedBox(height: 16),
              action!,
            ],
          ],
        ),
      ),
    );
  }
}
