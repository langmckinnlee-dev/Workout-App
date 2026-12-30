import 'package:flutter/foundation.dart';

/// Something on Home that can be moved. Their names are saved, so don't change
/// those.
enum HomeSection {
  workout("Today's workout"),
  challenges('Challenges'),
  goal('Weekly goal'),
  week('Last 7 days'),
  lifted('Lifted all time', half: true),
  water('Water', half: true),
  trophies('Trophies'),
  muscles('Your muscles');

  const HomeSection(this.title, {this.half = false});

  final String title;

  /// Whether it shares a row with another one like it.
  final bool half;
}

/// Which sections are on Home and which are in the menu, from top to bottom.
@immutable
class HomeLayout {
  const HomeLayout(this.home, this.menu);

  static const standard = HomeLayout(HomeSection.values, []);

  /// Reads what [toMap] saved. Sections that are missing, because they are newer
  /// than that, go on Home after the one they normally follow.
  factory HomeLayout.fromMap(Map<String, dynamic>? map) {
    final names = HomeSection.values.asNameMap();
    final seen = <HomeSection>{};
    List<HomeSection> read(String key) => [
          if (map?[key] case final List saved)
            for (final name in saved)
              if (names[name] case final section? when seen.add(section))
                section,
        ];
    final home = read('homeSections'), menu = read('menuSections');
    for (final (i, section) in HomeSection.values.indexed) {
      if (!seen.add(section)) continue;
      final before = i == 0 ? -1 : home.indexOf(HomeSection.values[i - 1]);
      home.insert(before < 0 && i > 0 ? home.length : before + 1, section);
    }
    return HomeLayout(home, menu);
  }

  final List<HomeSection> home;
  final List<HomeSection> menu;

  Map<String, dynamic> toMap() => {
        'homeSections': [for (final s in home) s.name],
        'menuSections': [for (final s in menu) s.name],
      };

  /// Both lists below each other, with null in between.
  List<HomeSection?> get all => [...home, null, ...menu];

  /// Moves [section] to number [to] of [all], counted without the section.
  HomeLayout move(HomeSection section, int to) {
    final rest = [...all]..remove(section);
    rest.insert(to.clamp(0, rest.length), section);
    final split = rest.indexOf(null);
    return HomeLayout(
      [...rest.take(split).nonNulls],
      [...rest.skip(split).nonNulls],
    );
  }

  HomeLayout toMenu(HomeSection section) => move(section, all.length);

  /// Puts it at the bottom of Home.
  HomeLayout toHome(HomeSection section) =>
      move(section, home.where((s) => s != section).length);

  @override
  bool operator ==(Object other) =>
      other is HomeLayout &&
      listEquals(home, other.home) &&
      listEquals(menu, other.menu);

  @override
  int get hashCode => Object.hash(Object.hashAll(home), Object.hashAll(menu));
}
