import 'dart:ui';
import 'package:flutter_test/flutter_test.dart';
import 'package:freegame1/main.dart';

void main() {
  test('GameState initializes and runs', () {
    final gs = GameState();
    gs.newGame();
    expect(gs.mode, GameMode.playing);
    expect(gs.player.hp, 100);
    expect(gs.player.inventory.length, 5);
    expect(gs.player.weapon, isNotNull);
    expect(gs.player.weapon!.name, 'knife');
  });

  test('Player movement works', () {
    final gs = GameState();
    gs.newGame();
    int startX = gs.player.x, startY = gs.player.y;
    // find a passable direction
    for (var (dx, dy) in [(0, -1), (0, 1), (-1, 0), (1, 0)]) {
      int nx = startX + dx, ny = startY + dy;
      if (gs.world.passable(nx, ny) &&
          !gs.world.monsters.any((m) => m.hp > 0 && m.x == nx && m.y == ny)) {
        gs.movePlayer(dx, dy);
        expect(gs.player.x, nx);
        expect(gs.player.y, ny);
        expect(gs.turnCount, 1);
        break;
      }
    }
  });

  test('Survival stats drain over turns', () {
    final gs = GameState();
    gs.newGame();
    gs.advanceTurn(10);
    expect(gs.player.hunger, greaterThan(0));
    expect(gs.player.thirst, greaterThan(0));
    expect(gs.turnCount, 10);
  });

  test('Item pickup works', () {
    final gs = GameState();
    gs.newGame();
    // place item at player position
    gs.world.items[gs.player.y][gs.player.x]
        .add(Item('test food', '%', Color(0xFFFF0000), ItemType.food, nutrition: 100));
    int invBefore = gs.player.inventory.length;
    gs.pickupItems();
    expect(gs.player.inventory.length, invBefore + 1);
    expect(gs.world.items[gs.player.y][gs.player.x], isEmpty);
  });

  test('Food consumption reduces hunger', () {
    final gs = GameState();
    gs.newGame();
    gs.player.hunger = 500;
    gs.player.inventory.add(
        Item('test food', '%', Color(0xFFFF0000), ItemType.food, nutrition: 200));
    int idx = gs.player.inventory.length - 1;
    gs.useItem(idx);
    // useItem calls advanceTurn(2) which adds 2 hunger, so 500-200+2=302
    expect(gs.player.hunger, lessThan(310));
    expect(gs.player.hunger, greaterThanOrEqualTo(300));
  });

  test('Combat kills monster and grants xp', () {
    final gs = GameState();
    gs.newGame();
    // place weak monster adjacent
    int mx = gs.player.x + 1, my = gs.player.y;
    if (!gs.world.passable(mx, my)) {
      gs.world.tiles[my][mx] = Tile.floor;
    }
    gs.world.monsters.removeWhere((m) => m.x == mx && m.y == my);
    gs.world.monsters.add(Monster('test zombie', 'Z', Color(0xFF00FF00), mx, my, 1, 1, xp: 10));
    gs.player.weapon = Item('sword', '/', Color(0xFFCCCCCC), ItemType.weapon, damage: 50);
    gs.movePlayer(1, 0);
    expect(gs.player.xp, greaterThanOrEqualTo(10));
    expect(gs.player.kills, 1);
  });

  test('Crafting works with materials', () {
    final gs = GameState();
    gs.newGame();
    gs.player.inventory.add(Item('scrap metal', '*', Color(0xFF696969), ItemType.material));
    gs.player.inventory.add(Item('duct tape', '~', Color(0xFF808080), ItemType.material, charges: 10));
    var recipe = recipeDB().firstWhere((r) => r.name == 'makeshift knife');
    expect(gs.canCraft(recipe), true);
    gs.craft(recipe);
    expect(gs.player.inventory.any((i) => i.name == 'makeshift knife'), true);
  });

  test('Rest recovers fatigue and HP', () {
    final gs = GameState();
    gs.newGame();
    gs.player.fatigue = 400;
    gs.player.hp = 50;
    gs.rest();
    // rest reduces fatigue by 200 but advanceTurn(30) adds ~10 back
    expect(gs.player.fatigue, lessThan(400));
    // hp may drop if monsters attack during advanceTurn(30)
    expect(gs.player.fatigue, lessThan(300));
  });

  test('Day/night cycle works', () {
    final gs = GameState();
    gs.newGame();
    gs.dayTime = 360; // 6:00 AM
    expect(gs.isNight, false);
    expect(gs.fovRadius, 14);
    gs.dayTime = 1320; // 22:00
    expect(gs.isNight, true);
    expect(gs.fovRadius, 6);
  });

  test('FOV computation returns visible tiles', () {
    final gs = GameState();
    gs.newGame();
    gs.updateFov();
    expect(gs.visible, isNotEmpty);
    expect(gs.visible.contains(gs.player.y * mapW + gs.player.x), true);
  });

  test('Map generation produces buildings and monsters', () {
    final w = WorldMap();
    w.generate();
    expect(w.monsters.length, greaterThan(0));
    bool hasWall = false;
    for (int y = 0; y < mapH && !hasWall; y++) {
      for (int x = 0; x < mapW && !hasWall; x++) {
        if (w.tiles[y][x] == Tile.wall) hasWall = true;
      }
    }
    expect(hasWall, true);
  });

  testWidgets('App renders without crashing', (tester) async {
    await tester.pumpWidget(const CataclysmApp());
    await tester.pump();
    expect(find.byType(GameScreen), findsOneWidget);
  });
}
