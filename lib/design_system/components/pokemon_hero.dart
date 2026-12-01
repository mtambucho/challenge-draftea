import 'package:material_ui/material_ui.dart';
import 'package:pokedex/design_system/tokens/app_motion.dart';

/// The flight of a Pokémon's sprite between its list card and the detail
/// (spec, F7, A1; `V2_Motion`, "Card → detail hero").
///
/// The card wraps its sprite in a [PokemonHero]; the detail wraps the slot
/// of its artwork in one with `landing: true`. In both directions the card's
/// sprite is what flies, scaled to the slot, and it is swapped at once for
/// whatever the other end shows: there is no cross-fade into the artwork
/// (D13).
///
/// The flight lasts as long as the page transition, which is
/// [AppMotion.heroTransition] (D32), on the [AppMotion.standard] curve. With
/// "reduce motion" on there is no flight: the page appears at once and the
/// sprite and the artwork stay where they are.
///
/// The detail keeps the same element for its landing slot while it goes
/// from loading to loaded, by giving it a global key: if the slot were
/// rebuilt mid-flight, Flutter would abort the flight with a fade.
class PokemonHero extends StatelessWidget {
  const new({
    required this.id,
    required this.child,
    this.landing = false,
    super.key,
  });

  final int id;
  final Widget child;

  /// Whether this is the detail end of the flight, the one that receives
  /// the card's sprite.
  final bool landing;

  /// The tag both ends share (`motion.heroTransition` in tokens.json).
  static String tagFor(int id) => 'mon-$id';

  @override
  Widget build(BuildContext context) {
    final reduced = AppMotion.reduced(context);
    return HeroMode(
      enabled: !reduced,
      child: Hero(
        tag: tagFor(id),
        curve: AppMotion.standard,
        // HeroMode only prevents new flights. If the preference changes in
        // flight, reveal the stationary child on this frame as well.
        placeholderBuilder: reduced ? (context, size, child) => child : null,
        // The sprite also follows a back swipe (iOS, macOS) or a predictive
        // back (Android).
        transitionOnUserGestures: true,
        // Flutter takes the shuttle from the destination, or else from the
        // source: the landing end is one of the two in both directions.
        flightShuttleBuilder: landing ? _cardSprite : null,
        child: child,
      ),
    );
  }

  /// The card's sprite: the source of a push, the destination of a pop.
  static Widget _cardSprite(
    BuildContext flightContext,
    Animation<double> animation,
    HeroFlightDirection direction,
    BuildContext fromHeroContext,
    BuildContext toHeroContext,
  ) {
    final card = direction == HeroFlightDirection.push
        ? fromHeroContext
        : toHeroContext;
    final sprite = (card.widget as Hero).child;
    // The overlay outlives changes to HeroMode. Watch the preference here,
    // too, so an existing shuttle disappears when the endpoints reappear.
    return Builder(
      builder: (context) =>
          AppMotion.reduced(context) ? const SizedBox.shrink() : sprite,
    );
  }
}
