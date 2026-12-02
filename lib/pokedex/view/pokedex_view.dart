import 'dart:async';

import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pokedex/data/repository/repository.dart';
import 'package:pokedex/design_system/design_system.dart';
import 'package:pokedex/failure/failure_view.dart';
import 'package:pokedex/l10n/l10n.dart';
import 'package:pokedex/navigation/app_routes.dart';
import 'package:pokedex/pokedex/cubit/pokedex_cubit.dart';
import 'package:pokedex/pokedex/view/widgets/pokedex_footer.dart';
import 'package:pokedex/pokedex/view/widgets/pokedex_header.dart';
import 'package:pokedex/pokedex/view/widgets/pokemon_card.dart';
import 'package:pokedex/pokedex/view/widgets/pokemon_card_skeleton.dart';

/// The list screen: header, grid and the states of spec F1.
class PokedexView extends StatelessWidget {
  const new({this.showRefreshButton = kIsWeb, super.key});

  /// Whether the header shows a refresh button. On Web, at any width, the
  /// button replaces pull-to-refresh, which a mouse cannot do; on iOS and
  /// Android pull-to-refresh is the only entry point.
  final bool showRefreshButton;

  /// How close to the end of the list, in logical pixels, the next page is
  /// requested.
  static const double loadMoreExtent = 800;

  static const int _skeletonCount = 12;

  @override
  Widget build(BuildContext context) {
    final scrollView = _LoadMoreTrigger(
      child: CustomScrollView(
        physics: const AlwaysScrollableScrollPhysics(),
        slivers: [
          PokedexHeader(showRefreshButton: showRefreshButton),
          const _SavedDataBanner(),
          const _PokedexBody(),
        ],
      ),
    );
    return BlocListener<PokedexCubit, PokedexState>(
      listenWhen: (previous, current) =>
          previous.isRefreshing &&
          !current.isRefreshing &&
          current.refreshFailure != null,
      listener: (context, state) {
        final l10n = context.l10n;
        final failure = state.refreshFailure!;
        NoticeSnackBar.show(
          context,
          icon: failure.icon,
          color: failure.colorIn(context.palette),
          message: switch (failure) {
            OfflineFailure() => l10n.pokedexRefreshOffline,
            NoResponseFailure() => l10n.pokedexRefreshNoResponse,
            ServerFailure() => l10n.pokedexRefreshError,
          },
        );
      },
      child: Scaffold(
        body: SafeArea(
          bottom: false,
          child: showRefreshButton
              ? scrollView
              : _pullToRefresh(context, scrollView),
        ),
      ),
    );
  }

  Widget _pullToRefresh(BuildContext context, Widget child) {
    final palette = context.palette;
    return RefreshIndicator(
      color: palette.accent,
      backgroundColor: palette.surface2,
      onRefresh: () => context.read<PokedexCubit>().refresh(),
      child: child,
    );
  }
}

/// Asks the Cubit for the next page when the user nears the end, and when
/// the content changes size and does not fill the viewport (for example,
/// a first page on a very tall window). The Cubit ignores the extra calls.
class _LoadMoreTrigger extends StatelessWidget {
  const new({required this.child});

  final Widget child;

  bool _check(BuildContext context, ScrollMetrics metrics) {
    if (metrics.axis == Axis.vertical &&
        metrics.extentAfter < PokedexView.loadMoreExtent) {
      unawaited(context.read<PokedexCubit>().loadMore());
    }
    return false;
  }

  @override
  Widget build(BuildContext context) {
    return NotificationListener<ScrollMetricsNotification>(
      onNotification: (notification) =>
          notification.depth == 0 && _check(context, notification.metrics),
      child: NotificationListener<ScrollUpdateNotification>(
        onNotification: (notification) =>
            notification.depth == 0 && _check(context, notification.metrics),
        child: child,
      ),
    );
  }
}

/// The saved-data banner under the header, while the items on screen are
/// saved data that could not be updated.
class _SavedDataBanner extends StatelessWidget {
  const new();

  @override
  Widget build(BuildContext context) {
    final notice = context.select<PokedexCubit, SavedDataNotice?>(
      (cubit) => cubit.state.status == PokedexStatus.success
          ? cubit.state.savedData
          : null,
    );
    if (notice == null) return const SliverToBoxAdapter();
    return SliverLayoutBuilder(
      builder: (context, constraints) {
        final inset = ResponsiveSliverGrid.horizontalInset(
          constraints.crossAxisExtent,
        );
        return SliverPadding(
          padding: EdgeInsets.fromLTRB(inset, 0, inset, AppSpacing.md),
          sliver: SliverToBoxAdapter(
            child: SavedDataNoticeBanner(notice: notice),
          ),
        );
      },
    );
  }
}

typedef _BodyState = ({
  PokedexStatus status,
  List<PokemonListItem> items,
  LoadFailure? failure,
});

class _PokedexBody extends StatelessWidget {
  const new();

  @override
  Widget build(BuildContext context) {
    // Only what the grid draws: the next-page status changes twice per
    // page, mid-scroll, and the footer already follows it on its own.
    final state = context.select<PokedexCubit, _BodyState>(
      (cubit) => (
        status: cubit.state.status,
        items: cubit.state.items,
        failure: cubit.state.failure,
      ),
    );
    final l10n = context.l10n;
    final palette = context.palette;

    switch (state.status) {
      case PokedexStatus.initial:
      case PokedexStatus.loading:
        return ResponsiveSliverGrid(
          itemCount: PokedexView._skeletonCount,
          childAspectRatio: PokemonCard.aspectRatio,
          minChildHeight: PokemonCard.minHeight,
          itemBuilder: (context, index) {
            final skeleton = PokemonCardSkeleton(index: index);
            // One label for the whole grid; the blocks themselves are
            // decorative.
            if (index > 0) return skeleton;
            return Semantics(label: l10n.pokedexLoadingLabel, child: skeleton);
          },
        );
      case PokedexStatus.failure:
        final failure = state.failure!;
        return SliverFillRemaining(
          hasScrollBody: false,
          child: StateView(
            icon: failure.icon,
            color: failure.colorIn(palette),
            title: switch (failure) {
              OfflineFailure() => l10n.pokedexOfflineTitle,
              NoResponseFailure() => l10n.errorNoResponseTitle,
              ServerFailure() => l10n.pokedexErrorTitle,
            },
            message: switch (failure) {
              OfflineFailure() => l10n.pokedexOfflineMessage,
              NoResponseFailure() => l10n.errorNoResponseMessage,
              ServerFailure() => l10n.pokedexErrorMessage,
            },
            action: (
              label: l10n.retryButton,
              icon: Icons.refresh_rounded,
              onPressed: context.read<PokedexCubit>().retry,
            ),
          ),
        );
      case PokedexStatus.success when state.items.isEmpty:
        return SliverFillRemaining(
          hasScrollBody: false,
          child: StateView(
            icon: Icons.search_rounded,
            // Violet, as in the design of this state.
            color: palette.listTints[4],
            title: l10n.pokedexEmptyTitle,
            message: l10n.pokedexEmptyMessage,
          ),
        );
      case PokedexStatus.success:
        final items = state.items;
        return SliverMainAxisGroup(
          slivers: [
            ResponsiveSliverGrid(
              itemCount: items.length,
              childAspectRatio: PokemonCard.aspectRatio,
              minChildHeight: PokemonCard.minHeight,
              itemBuilder: (context, index) => PokemonCard(
                key: ValueKey(items[index].id),
                pokemon: items[index],
                onTap: () => context.goNamed(
                  AppRoutes.pokemonDetail,
                  pathParameters: {'id': '${items[index].id}'},
                ),
              ),
            ),
            const SliverToBoxAdapter(child: PokedexFooter()),
          ],
        );
    }
  }
}
