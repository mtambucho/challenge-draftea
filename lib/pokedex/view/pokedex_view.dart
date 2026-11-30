import 'dart:async';

import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pokedex/app/app_router.dart';
import 'package:pokedex/design_system/design_system.dart';
import 'package:pokedex/l10n/l10n.dart';
import 'package:pokedex/pokedex/cubit/pokedex_cubit.dart';
import 'package:pokedex/pokedex/view/widgets/pokedex_footer.dart';
import 'package:pokedex/pokedex/view/widgets/pokedex_header.dart';
import 'package:pokedex/pokedex/view/widgets/pokemon_card.dart';
import 'package:pokedex/pokedex/view/widgets/pokemon_card_skeleton.dart';

/// The list screen: header, grid and the states of spec F1.
class PokedexView extends StatelessWidget {
  const new({this.showRefreshButton = kIsWeb, super.key});

  /// Whether the header shows a refresh button. On Web there is no
  /// pull-to-refresh gesture with a mouse, so the button replaces it.
  final bool showRefreshButton;

  /// How close to the end of the list, in logical pixels, the next page is
  /// requested.
  static const double loadMoreExtent = 800;

  static const int _skeletonCount = 12;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    return BlocListener<PokedexCubit, PokedexState>(
      listenWhen: (previous, current) =>
          previous.isRefreshing &&
          !current.isRefreshing &&
          current.refreshFailure != null,
      listener: (context, state) {
        final l10n = context.l10n;
        final message = switch (state.refreshFailure!) {
          PokedexFailure.offline => l10n.pokedexRefreshOffline,
          PokedexFailure.noResponse => l10n.pokedexRefreshNoResponse,
          PokedexFailure.badResponse => l10n.pokedexRefreshError,
        };
        ScaffoldMessenger.of(context)
          ..hideCurrentSnackBar()
          ..showSnackBar(SnackBar(content: Text(message)));
      },
      child: Scaffold(
        body: SafeArea(
          bottom: false,
          child: RefreshIndicator(
            color: palette.accent,
            backgroundColor: palette.surface2,
            onRefresh: () => context.read<PokedexCubit>().refresh(),
            child: _LoadMoreTrigger(
              child: CustomScrollView(
                physics: const AlwaysScrollableScrollPhysics(),
                slivers: [
                  SliverToBoxAdapter(
                    child: PokedexHeader(showRefreshButton: showRefreshButton),
                  ),
                  const _PokedexBody(),
                ],
              ),
            ),
          ),
        ),
      ),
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

class _PokedexBody extends StatelessWidget {
  const new();

  @override
  Widget build(BuildContext context) {
    final state = context.watch<PokedexCubit>().state;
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
        final (icon, color, title, message) = switch (state.failure) {
          // As in the design: cloud_off on the info colour.
          PokedexFailure.offline => (
            Icons.cloud_off_rounded,
            palette.info,
            l10n.pokedexOfflineTitle,
            l10n.pokedexOfflineMessage,
          ),
          PokedexFailure.noResponse => (
            Icons.cloud_off_rounded,
            palette.info,
            l10n.errorNoResponseTitle,
            l10n.errorNoResponseMessage,
          ),
          PokedexFailure.badResponse || null => (
            Icons.warning_amber_rounded,
            palette.error,
            l10n.pokedexErrorTitle,
            l10n.pokedexErrorMessage,
          ),
        };
        return SliverFillRemaining(
          hasScrollBody: false,
          child: StateView(
            icon: icon,
            color: color,
            title: title,
            message: message,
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
        final savedData = state.savedData;
        return SliverMainAxisGroup(
          slivers: [
            if (savedData != null)
              SliverToBoxAdapter(child: _SavedDataBanner(savedData)),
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

/// The notice above the grid when some page is saved data that could not
/// be updated (spec, F3).
class _SavedDataBanner extends StatelessWidget {
  const new(this.savedData);

  final PokedexSavedData savedData;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return LayoutBuilder(
      builder: (context, constraints) {
        final inset = ResponsiveSliverGrid.horizontalInset(
          constraints.maxWidth,
        );
        return Padding(
          padding: EdgeInsets.fromLTRB(inset, 0, inset, AppSpacing.md),
          child: switch (savedData) {
            PokedexSavedData.offline => NoticeBanner(
              icon: Icons.cloud_off_rounded,
              message: l10n.savedDataOffline,
            ),
            PokedexSavedData.couldNotUpdate => NoticeBanner(
              icon: Icons.history_rounded,
              message: l10n.savedDataCouldNotUpdate,
            ),
          },
        );
      },
    );
  }
}
