import 'dart:math';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

void main() => runApp(const CataclysmApp());

class CataclysmApp extends StatelessWidget {
  const CataclysmApp({super.key});
  @override
  Widget build(BuildContext context) => MaterialApp(
        title: 'Cataclysm Flutter',
        theme: ThemeData.dark(),
        home: const GameScreen(),
        debugShowCheckedModeBanner: false,
      );
}

// ─── Data ───────────────────────────────────────────────────────────

enum Tile {
  floor('.', Color(0xFF666666)),
  grass(',', Color(0xFF228B22)),
  dirt('.', Color(0xFF8B6914)),
  road('#', Color(0xFF555555)),
  wall('#', Color(0xFFAAAAAA)),
  window('+', Color(0xFF4488CC)),
  door('+', Color(0xFF8B4513)),
  doorOpen('/', Color(0xFF8B4513)),
  tree('T', Color(0xFF006400)),
  water('~', Color(0xFF1E90FF)),
  deepWater('~', Color(0xFF0000CD)),
  bush('"', Color(0xFF32CD32)),
  rubble('.', Color(0xFF888888)),
  car('O', Color(0xFFCC0000)),
  counter('=', Color(0xFF8B7355)),
  shelf('|', Color(0xFF8B7355)),
  bed('#', Color(0xFFCD853F)),
  fridge('[', Color(0xFFB0C4DE)),
  stairsDown('>', Color(0xFFFFFF00)),
  stairsUp('<', Color(0xFFFFFF00));

  final String ch;
  final Color color;
  const Tile(this.ch, this.color);
  bool get blocks =>
      this == wall || this == window || this == tree || this == deepWater || this == car;
  bool get isWater => this == water || this == deepWater;
}

enum ItemType { food, drink, weapon, armor, tool, material, ammo, medical, clothing }

class Item {
  final String name;
  final String ch;
  final Color color;
  final ItemType type;
  final int damage;
  final int armor;
  final int nutrition;
  final int quench;
  int charges;
  int count;
  Item(this.name, this.ch, this.color, this.type,
      {this.damage = 0, this.armor = 0, this.nutrition = 0, this.quench = 0,
       this.charges = 1, this.count = 1});
  Item copy() => Item(name, ch, color, type,
      damage: damage, armor: armor, nutrition: nutrition, quench: quench,
      charges: charges, count: count);
}

class Recipe {
  final String name;
  final Map<String, int> materials;
  final Item result;
  final int turns;
  Recipe(this.name, this.materials, this.result, this.turns);
}

class Monster {
  String name;
  String ch;
  Color color;
  int x, y;
  int hp, maxHp;
  int atk;
  int speed;
  int xp;
  bool awake;
  int lastMoveT;
  Monster(this.name, this.ch, this.color, this.x, this.y, this.hp, this.atk,
      {this.speed = 100, this.xp = 5, this.awake = false})
      : maxHp = hp, lastMoveT = 0;
}

class Player {
  int x, y;
  int hp, maxHp;
  int stamina, maxStamina;
  int hunger, thirst, fatigue;
  int str, dex, intel, per;
  int xp, level;
  int kills;
  List<Item> inventory = [];
  Item? weapon;
  Item? armor;
  int morale;
  Player(this.x, this.y)
      : hp = 100, maxHp = 100, stamina = 100, maxStamina = 100,
        hunger = 0, thirst = 0, fatigue = 0,
        str = 8, dex = 8, intel = 8, per = 8,
        xp = 0, level = 1, kills = 0, morale = 50;
}

// ─── Items DB ───────────────────────────────────────────────────────

final _rng = Random();

List<Item> itemDB() => [
  Item('canned beans', '%', const Color(0xFFCD853F), ItemType.food, nutrition: 200, quench: 10),
  Item('jerky', '%', const Color(0xFF8B4513), ItemType.food, nutrition: 150),
  Item('energy bar', '%', const Color(0xFFDAA520), ItemType.food, nutrition: 120),
  Item('MRE', '%', const Color(0xFF556B2F), ItemType.food, nutrition: 350, quench: 30),
  Item('apple', '%', const Color(0xFFFF0000), ItemType.food, nutrition: 80, quench: 20),
  Item('raw meat', '%', const Color(0xFFDC143C), ItemType.food, nutrition: 100),
  Item('water bottle', '!', const Color(0xFF00BFFF), ItemType.drink, quench: 250),
  Item('soda', '!', const Color(0xFFFF6347), ItemType.drink, quench: 180, nutrition: 40),
  Item('coffee', '!', const Color(0xFF8B4513), ItemType.drink, quench: 100),
  Item('baseball bat', '/', const Color(0xFF8B4513), ItemType.weapon, damage: 12),
  Item('crowbar', '/', const Color(0xFF708090), ItemType.weapon, damage: 14),
  Item('knife', '/', const Color(0xFFC0C0C0), ItemType.weapon, damage: 10),
  Item('machete', '/', const Color(0xFFC0C0C0), ItemType.weapon, damage: 18),
  Item('fire axe', '/', const Color(0xFFFF4500), ItemType.weapon, damage: 22),
  Item('pipe', '/', const Color(0xFF808080), ItemType.weapon, damage: 8),
  Item('nail bat', '/', const Color(0xFF8B4513), ItemType.weapon, damage: 16),
  Item('pistol', ')', const Color(0xFF696969), ItemType.weapon, damage: 26),
  Item('shotgun', ')', const Color(0xFF8B4513), ItemType.weapon, damage: 35),
  Item('9mm ammo', '=', const Color(0xFFDAA520), ItemType.ammo, charges: 15),
  Item('shotgun shells', '=', const Color(0xFFFF4500), ItemType.ammo, charges: 8),
  Item('hoodie', '[', const Color(0xFF4169E1), ItemType.armor, armor: 2),
  Item('leather jacket', '[', const Color(0xFF8B4513), ItemType.armor, armor: 5),
  Item('kevlar vest', '[', const Color(0xFF2F4F4F), ItemType.armor, armor: 10),
  Item('bandage', '+', const Color(0xFFFFFFFF), ItemType.medical, charges: 3),
  Item('first aid kit', '+', const Color(0xFFFF0000), ItemType.medical, charges: 5),
  Item('painkiller', '+', const Color(0xFFFFFF00), ItemType.medical, charges: 5),
  Item('antibiotics', '+', const Color(0xFF00FF00), ItemType.medical, charges: 3),
  Item('2x4 plank', '/', const Color(0xFFDEB887), ItemType.material),
  Item('nails', '*', const Color(0xFFC0C0C0), ItemType.material, charges: 20),
  Item('duct tape', '~', const Color(0xFF808080), ItemType.material, charges: 10),
  Item('scrap metal', '*', const Color(0xFF696969), ItemType.material),
  Item('rag', ',', const Color(0xFFDCDCDC), ItemType.material, charges: 5),
  Item('string', '~', const Color(0xFFFFFFE0), ItemType.material, charges: 10),
  Item('flashlight', '(', const Color(0xFFFFFF00), ItemType.tool, charges: 100),
  Item('lighter', '(', const Color(0xFFFF4500), ItemType.tool, charges: 50),
  Item('hammer', '(', const Color(0xFF808080), ItemType.tool, damage: 8),
  Item('wrench', '(', const Color(0xFF696969), ItemType.tool, damage: 6),
];

List<Recipe> recipeDB() => [
  Recipe('nail bat', {'baseball bat': 1, 'nails': 5},
      Item('nail bat', '/', const Color(0xFF8B4513), ItemType.weapon, damage: 16), 4),
  Recipe('bandage', {'rag': 2},
      Item('bandage', '+', const Color(0xFFFFFFFF), ItemType.medical, charges: 2), 2),
  Recipe('barricade', {'2x4 plank': 2, 'nails': 4},
      Item('barricade', '#', const Color(0xFFDEB887), ItemType.material), 6),
  Recipe('makeshift knife', {'scrap metal': 1, 'duct tape': 1},
      Item('makeshift knife', '/', const Color(0xFF808080), ItemType.weapon, damage: 8), 3),
  Recipe('splint', {'2x4 plank': 1, 'rag': 1},
      Item('splint', '+', const Color(0xFFDEB887), ItemType.medical, charges: 1), 3),
  Recipe('molotov', {'soda': 1, 'rag': 1},
      Item('molotov', '*', const Color(0xFFFF4500), ItemType.weapon, damage: 30, charges: 1), 3),
];

// ─── Map Gen ────────────────────────────────────────────────────────

const mapW = 120, mapH = 120;

class WorldMap {
  late List<List<Tile>> tiles;
  late List<List<List<Item>>> items;
  late List<Monster> monsters;

  void generate() {
    tiles = List.generate(mapH, (_) => List.filled(mapW, Tile.grass));
    items = List.generate(mapH, (_) => List.generate(mapW, (_) => <Item>[]));
    monsters = [];

    for (int y = 0; y < mapH; y++) {
      for (int x = 0; x < mapW; x++) {
        double r = _rng.nextDouble();
        if (r < 0.03) tiles[y][x] = Tile.tree;
        else if (r < 0.08) tiles[y][x] = Tile.bush;
        else if (r < 0.10) tiles[y][x] = Tile.dirt;
      }
    }

    // roads
    for (int x = 0; x < mapW; x++) {
      for (int dy = -1; dy <= 1; dy++) {
        int y = mapH ~/ 2 + dy;
        if (y >= 0 && y < mapH) tiles[y][x] = Tile.road;
      }
    }
    for (int y = 0; y < mapH; y++) {
      for (int dx = -1; dx <= 1; dx++) {
        int x = mapW ~/ 2 + dx;
        if (x >= 0 && x < mapW) tiles[y][x] = Tile.road;
      }
    }

    _placeBuildings();
    _scatterItems();
    _spawnMonsters();

    // water pond
    int px = 20 + _rng.nextInt(20), py = 20 + _rng.nextInt(20);
    for (int dy = -3; dy <= 3; dy++) {
      for (int dx = -3; dx <= 3; dx++) {
        int nx = px + dx, ny = py + dy;
        if (nx >= 0 && nx < mapW && ny >= 0 && ny < mapH) {
          double d = sqrt((dx * dx + dy * dy).toDouble());
          if (d < 2) tiles[ny][nx] = Tile.deepWater;
          else if (d < 3.5) tiles[ny][nx] = Tile.water;
        }
      }
    }

    // cars on road
    for (int x = 5; x < mapW - 5; x += 8 + _rng.nextInt(12)) {
      int y = mapH ~/ 2;
      if (tiles[y][x] == Tile.road) {
        tiles[y][x] = Tile.car;
        if (_rng.nextBool()) _dropRandomItems(x, y, 1 + _rng.nextInt(2));
      }
    }
  }

  void _placeBuildings() {
    List<Rect> placed = [];
    for (int i = 0; i < 18; i++) {
      int bw = 6 + _rng.nextInt(6);
      int bh = 5 + _rng.nextInt(5);
      int bx = 3 + _rng.nextInt(mapW - bw - 6);
      int by = 3 + _rng.nextInt(mapH - bh - 6);
      Rect r = Rect.fromLTWH(bx.toDouble(), by.toDouble(), bw.toDouble(), bh.toDouble());
      if (placed.any((p) => p.overlaps(r.inflate(3)))) continue;
      placed.add(r);

      for (int y = by; y < by + bh; y++) {
        for (int x = bx; x < bx + bw; x++) {
          if (y == by || y == by + bh - 1 || x == bx || x == bx + bw - 1) {
            tiles[y][x] = Tile.wall;
          } else {
            tiles[y][x] = Tile.floor;
          }
        }
      }

      // door
      int side = _rng.nextInt(4);
      int dx, dy;
      switch (side) {
        case 0: dx = bx + 1 + _rng.nextInt(bw - 2); dy = by;
        case 1: dx = bx + 1 + _rng.nextInt(bw - 2); dy = by + bh - 1;
        case 2: dx = bx; dy = by + 1 + _rng.nextInt(bh - 2);
        default: dx = bx + bw - 1; dy = by + 1 + _rng.nextInt(bh - 2);
      }
      tiles[dy][dx] = Tile.door;

      // windows
      for (int w = 0; w < 2; w++) {
        int ws = _rng.nextInt(4);
        int wx, wy;
        switch (ws) {
          case 0: wx = bx + 1 + _rng.nextInt(bw - 2); wy = by;
          case 1: wx = bx + 1 + _rng.nextInt(bw - 2); wy = by + bh - 1;
          case 2: wx = bx; wy = by + 1 + _rng.nextInt(bh - 2);
          default: wx = bx + bw - 1; wy = by + 1 + _rng.nextInt(bh - 2);
        }
        if (tiles[wy][wx] == Tile.wall) tiles[wy][wx] = Tile.window;
      }

      _furnishBuilding(bx, by, bw, bh, i);
    }
  }

  void _furnishBuilding(int bx, int by, int bw, int bh, int idx) {
    int type = idx % 4;
    for (int y = by + 1; y < by + bh - 1; y++) {
      for (int x = bx + 1; x < bx + bw - 1; x++) {
        if (tiles[y][x] != Tile.floor) continue;
        switch (type) {
          case 0:
            if (x == bx + 1 && y == by + 1) tiles[y][x] = Tile.bed;
            if (x == bx + bw - 2 && y == by + 1) tiles[y][x] = Tile.fridge;
            if (x == bx + bw - 2 && y == by + bh - 2) tiles[y][x] = Tile.counter;
          case 1:
            if ((x - bx) % 2 == 0 && y > by + 1 && y < by + bh - 2) tiles[y][x] = Tile.shelf;
          case 2:
            if (y == by + 1 && (x - bx) > 1) tiles[y][x] = Tile.counter;
          case 3:
            if ((x + y) % 3 == 0) tiles[y][x] = Tile.counter;
        }
      }
    }
    int itemCount = 2 + _rng.nextInt(4);
    for (int i = 0; i < itemCount; i++) {
      int ix = bx + 1 + _rng.nextInt(bw - 2);
      int iy = by + 1 + _rng.nextInt(bh - 2);
      if (!tiles[iy][ix].blocks) _dropRandomItems(ix, iy, 1);
    }
  }

  void _dropRandomItems(int x, int y, int count) {
    final db = itemDB();
    for (int i = 0; i < count; i++) {
      items[y][x].add(db[_rng.nextInt(db.length)].copy());
    }
  }

  void _scatterItems() {
    for (int i = 0; i < 80; i++) {
      int x = _rng.nextInt(mapW), y = _rng.nextInt(mapH);
      if (!tiles[y][x].blocks) _dropRandomItems(x, y, 1);
    }
  }

  void _spawnMonsters() {
    for (int i = 0; i < 60; i++) {
      int x = _rng.nextInt(mapW), y = _rng.nextInt(mapH);
      if (tiles[y][x].blocks) continue;
      int type = _rng.nextInt(8);
      switch (type) {
        case 0: case 1: case 2:
          monsters.add(Monster('zombie', 'Z', const Color(0xFF00FF00), x, y, 30, 8, xp: 5));
        case 3:
          monsters.add(Monster('tough zombie', 'Z', const Color(0xFF00AA00), x, y, 60, 12, xp: 12));
        case 4:
          monsters.add(Monster('zombie dog', 'd', const Color(0xFF00DD00), x, y, 20, 10, speed: 150, xp: 8));
        case 5:
          monsters.add(Monster('skeleton', 's', const Color(0xFFCCCCCC), x, y, 25, 6, xp: 4));
        case 6:
          monsters.add(Monster('feral runner', 'R', const Color(0xFFFF4444), x, y, 35, 14, speed: 130, xp: 15));
        case 7:
          monsters.add(Monster('bloated zombie', 'B', const Color(0xFF00BB00), x, y, 80, 15, speed: 60, xp: 20));
      }
    }
  }

  bool inBounds(int x, int y) => x >= 0 && x < mapW && y >= 0 && y < mapH;
  bool passable(int x, int y) => inBounds(x, y) && !tiles[y][x].blocks;
}

// ─── FOV ─────────────────────────────────────────────────────────────

Set<int> computeFov(WorldMap map, int cx, int cy, int radius) {
  Set<int> visible = {cy * mapW + cx};
  for (int i = 0; i < 360; i++) {
    double ax = cos(i * pi / 180), ay = sin(i * pi / 180);
    double px = cx + 0.5, py = cy + 0.5;
    for (int j = 0; j < radius; j++) {
      int tx = px.floor(), ty = py.floor();
      if (!map.inBounds(tx, ty)) break;
      visible.add(ty * mapW + tx);
      if (map.tiles[ty][tx].blocks) break;
      px += ax;
      py += ay;
    }
  }
  return visible;
}

// ─── Messages ────────────────────────────────────────────────────────

class MsgLog {
  final List<(String, Color)> messages = [];
  void add(String s, [Color c = const Color(0xFFCCCCCC)]) {
    messages.add((s, c));
    if (messages.length > 200) messages.removeAt(0);
  }
}

// ─── Game State ──────────────────────────────────────────────────────

enum GameMode { title, playing, dead, inventory, crafting, look }

class GameState {
  late WorldMap world;
  late Player player;
  final MsgLog log = MsgLog();
  GameMode mode = GameMode.title;
  int turnCount = 0;
  int dayTime = 360;
  Set<int> visible = {};
  Set<int> explored = {};
  int invCursor = 0;
  int craftCursor = 0;
  int lookX = 0, lookY = 0;

  String get timeStr {
    int h = (dayTime ~/ 60) % 24, m = dayTime % 60;
    return '${h.toString().padLeft(2, '0')}:${m.toString().padLeft(2, '0')}';
  }

  bool get isNight {
    int h = (dayTime ~/ 60) % 24;
    return h < 6 || h >= 21;
  }

  int get fovRadius => isNight ? 6 : 14;

  void newGame() {
    world = WorldMap();
    world.generate();
    int px = mapW ~/ 2, py = mapH ~/ 2 - 5;
    while (!world.passable(px, py)) {
      px += _rng.nextInt(3) - 1;
      py += _rng.nextInt(3) - 1;
    }
    player = Player(px, py);
    player.inventory.add(Item('knife', '/', const Color(0xFFC0C0C0), ItemType.weapon, damage: 10));
    player.inventory.add(Item('water bottle', '!', const Color(0xFF00BFFF), ItemType.drink, quench: 250));
    player.inventory.add(Item('canned beans', '%', const Color(0xFFCD853F), ItemType.food, nutrition: 200));
    player.inventory.add(Item('bandage', '+', const Color(0xFFFFFFFF), ItemType.medical, charges: 3));
    player.inventory.add(Item('flashlight', '(', const Color(0xFFFFFF00), ItemType.tool, charges: 100));
    player.weapon = player.inventory[0];
    turnCount = 0;
    dayTime = 360;
    mode = GameMode.playing;
    log.messages.clear();
    log.add('You wake up. The world has ended.', const Color(0xFFFFFF00));
    log.add('Find shelter, food, and weapons. Stay alive.', const Color(0xFFCCCCCC));
    updateFov();
  }

  void updateFov() {
    visible = computeFov(world, player.x, player.y, fovRadius);
    explored.addAll(visible);
  }

  void advanceTurn([int n = 1]) {
    for (int i = 0; i < n; i++) {
      turnCount++;
      dayTime = (dayTime + 1) % 1440;
      player.hunger = min(1000, player.hunger + 1);
      player.thirst = min(1000, player.thirst + 2);
      if (turnCount % 3 == 0) player.fatigue = min(1000, player.fatigue + 1);
      if (player.stamina < player.maxStamina) {
        player.stamina = min(player.maxStamina, player.stamina + 1);
      }
      if (player.hunger >= 900) {
        player.hp -= 1;
        if (turnCount % 50 == 0) log.add('You are starving!', const Color(0xFFFF4444));
      }
      if (player.thirst >= 900) {
        player.hp -= 2;
        if (turnCount % 50 == 0) log.add('You are dying of thirst!', const Color(0xFFFF4444));
      }
      if (player.fatigue >= 800) {
        player.stamina = max(0, player.stamina - 2);
        if (turnCount % 100 == 0) log.add('You can barely keep your eyes open...', const Color(0xFFAAAA00));
      }
      _tickMonsters();
      if (player.hp <= 0) {
        mode = GameMode.dead;
        log.add('You have died. Press ENTER to restart.', const Color(0xFFFF0000));
      }
    }
    updateFov();
  }

  void _tickMonsters() {
    for (var m in world.monsters) {
      if (m.hp <= 0) continue;
      int dist = (m.x - player.x).abs() + (m.y - player.y).abs();
      if (!m.awake && dist < fovRadius && visible.contains(m.y * mapW + m.x)) {
        if (dist < 8 || _rng.nextDouble() < 0.3) m.awake = true;
      }
      if (!m.awake) continue;
      m.lastMoveT += m.speed;
      if (m.lastMoveT < 100) continue;
      m.lastMoveT -= 100;

      if (dist <= 1) {
        int dmg = max(1, m.atk - (player.armor?.armor ?? 0));
        dmg = max(1, dmg + _rng.nextInt(5) - 2);
        player.hp -= dmg;
        log.add('${m.name} hits you for $dmg damage!', const Color(0xFFFF6666));
      } else if (dist < 20) {
        int dx = (player.x - m.x).sign;
        int dy = (player.y - m.y).sign;
        if ((player.x - m.x).abs() >= (player.y - m.y).abs()) {
          if (_tryMoveMonster(m, m.x + dx, m.y)) continue;
          if (_tryMoveMonster(m, m.x, m.y + dy)) continue;
        } else {
          if (_tryMoveMonster(m, m.x, m.y + dy)) continue;
          if (_tryMoveMonster(m, m.x + dx, m.y)) continue;
        }
        _tryMoveMonster(m, m.x + _rng.nextInt(3) - 1, m.y + _rng.nextInt(3) - 1);
      }
    }
  }

  bool _tryMoveMonster(Monster m, int nx, int ny) {
    if (!world.passable(nx, ny)) return false;
    if (nx == player.x && ny == player.y) return false;
    if (world.monsters.any((o) => o != m && o.hp > 0 && o.x == nx && o.y == ny)) return false;
    m.x = nx;
    m.y = ny;
    return true;
  }

  void movePlayer(int dx, int dy) {
    if (mode != GameMode.playing) return;
    int nx = player.x + dx, ny = player.y + dy;
    if (!world.inBounds(nx, ny)) return;
    if (world.tiles[ny][nx] == Tile.door) {
      world.tiles[ny][nx] = Tile.doorOpen;
      log.add('You open the door.');
      advanceTurn();
      return;
    }
    if (world.tiles[ny][nx].blocks) return;
    Monster? mon = world.monsters.cast<Monster?>().firstWhere(
        (m) => m!.hp > 0 && m.x == nx && m.y == ny, orElse: () => null);
    if (mon != null) {
      _attackMonster(mon);
      advanceTurn();
      return;
    }
    player.x = nx;
    player.y = ny;
    var ground = world.items[ny][nx];
    if (ground.isNotEmpty) {
      log.add('You see: ${ground.map((i) => i.name).join(", ")}', const Color(0xFF88AACC));
    }
    advanceTurn();
  }

  void _attackMonster(Monster m) {
    int wpnDmg = player.weapon?.damage ?? 4;
    int dmg = max(1, wpnDmg + player.str ~/ 2 + _rng.nextInt(5) - 2);
    bool crit = _rng.nextDouble() < 0.1;
    if (crit) {
      dmg = (dmg * 1.8).round();
      log.add('Critical hit!', const Color(0xFFFFFF00));
    }
    m.hp -= dmg;
    player.stamina = max(0, player.stamina - 3);
    if (m.hp <= 0) {
      log.add('You kill the ${m.name}! (+${m.xp} xp)', const Color(0xFF00FF00));
      player.xp += m.xp;
      player.kills++;
      if (_rng.nextDouble() < 0.4) {
        world.items[m.y][m.x].add(itemDB()[_rng.nextInt(itemDB().length)].copy());
      }
      _checkLevelUp();
    } else {
      log.add('You hit the ${m.name} for $dmg. (${m.hp}/${m.maxHp})', const Color(0xFFCCCC00));
    }
  }

  void _checkLevelUp() {
    int needed = player.level * 30;
    if (player.xp >= needed) {
      player.xp -= needed;
      player.level++;
      player.maxHp += 10;
      player.hp = min(player.hp + 20, player.maxHp);
      player.str += 1;
      player.maxStamina += 5;
      log.add('LEVEL UP! You are now level ${player.level}!', const Color(0xFFFFFF00));
    }
  }

  void pickupItems() {
    var ground = world.items[player.y][player.x];
    if (ground.isEmpty) { log.add('Nothing to pick up here.'); return; }
    for (var item in ground) {
      player.inventory.add(item);
      log.add('Picked up ${item.name}.', const Color(0xFF88FF88));
    }
    ground.clear();
    advanceTurn();
  }

  void useItem(int idx) {
    if (idx < 0 || idx >= player.inventory.length) return;
    var item = player.inventory[idx];
    switch (item.type) {
      case ItemType.food:
        player.hunger = max(0, player.hunger - item.nutrition);
        player.morale = min(100, player.morale + 5);
        log.add('You eat the ${item.name}.', const Color(0xFF88FF88));
        if (item.quench > 0) player.thirst = max(0, player.thirst - item.quench);
        player.inventory.removeAt(idx);
        advanceTurn(2);
      case ItemType.drink:
        player.thirst = max(0, player.thirst - item.quench);
        if (item.nutrition > 0) player.hunger = max(0, player.hunger - item.nutrition);
        log.add('You drink the ${item.name}.', const Color(0xFF88CCFF));
        player.inventory.removeAt(idx);
        advanceTurn(2);
      case ItemType.medical:
        if (item.name.contains('bandage') || item.name.contains('first aid')) {
          int heal = item.name.contains('first aid') ? 30 : 15;
          player.hp = min(player.maxHp, player.hp + heal);
          log.add('You use the ${item.name}. (+$heal HP)', const Color(0xFF88FF88));
        } else if (item.name.contains('painkiller')) {
          player.morale = min(100, player.morale + 20);
          log.add('You take a painkiller.', const Color(0xFF88FF88));
        } else {
          player.hp = min(player.maxHp, player.hp + 10);
          log.add('You use ${item.name}.', const Color(0xFF88FF88));
        }
        item.charges--;
        if (item.charges <= 0) player.inventory.removeAt(idx);
        advanceTurn(3);
      case ItemType.weapon:
        player.weapon = item;
        log.add('You wield the ${item.name}.', const Color(0xFFCCCCFF));
      case ItemType.armor:
        player.armor = item;
        log.add('You wear the ${item.name}.', const Color(0xFFCCCCFF));
      default:
        log.add("You can't use that directly.");
    }
  }

  void dropItem(int idx) {
    if (idx < 0 || idx >= player.inventory.length) return;
    var item = player.inventory.removeAt(idx);
    if (player.weapon == item) player.weapon = null;
    if (player.armor == item) player.armor = null;
    world.items[player.y][player.x].add(item);
    log.add('You drop the ${item.name}.');
    advanceTurn();
  }

  bool canCraft(Recipe r) {
    for (var e in r.materials.entries) {
      int have = player.inventory.where((i) => i.name == e.key).length;
      if (have < e.value) return false;
    }
    return true;
  }

  void craft(Recipe r) {
    if (!canCraft(r)) return;
    for (var e in r.materials.entries) {
      int need = e.value;
      player.inventory.removeWhere((i) {
        if (i.name == e.key && need > 0) { need--; return true; }
        return false;
      });
    }
    player.inventory.add(r.result.copy());
    log.add('You craft a ${r.name}!', const Color(0xFF88FF88));
    advanceTurn(r.turns);
  }

  void rest() {
    player.fatigue = max(0, player.fatigue - 200);
    player.hp = min(player.maxHp, player.hp + 10);
    player.stamina = player.maxStamina;
    log.add('You rest for a while...', const Color(0xFF8888FF));
    advanceTurn(30);
  }

  void doWait() {
    log.add('You wait...');
    advanceTurn(5);
  }
}

// ─── Rendering ──────────────────────────────────────────────────────

class GamePainter extends CustomPainter {
  final GameState state;
  final Size cellSize;
  GamePainter(this.state, this.cellSize);

  @override
  void paint(Canvas canvas, Size size) {
    if (state.mode == GameMode.title) { _drawTitle(canvas, size); return; }

    int viewW = (size.width / cellSize.width).floor();
    int viewH = (size.height / cellSize.height).floor() - 6;
    int camX = (state.player.x - viewW ~/ 2).clamp(0, max(0, mapW - viewW));
    int camY = (state.player.y - viewH ~/ 2).clamp(0, max(0, mapH - viewH));
    double nightDim = state.isNight ? 0.5 : 1.0;

    for (int vy = 0; vy < viewH; vy++) {
      for (int vx = 0; vx < viewW; vx++) {
        int mx = camX + vx, my = camY + vy;
        if (!state.world.inBounds(mx, my)) continue;
        int key = my * mapW + mx;
        bool vis = state.visible.contains(key);
        bool expl = state.explored.contains(key);
        if (!expl) continue;

        Tile t = state.world.tiles[my][mx];
        Color c = t.color;
        if (!vis) {
          c = Color.fromARGB(255, (c.r * 0.3).round(), (c.g * 0.3).round(), (c.b * 0.3).round());
        } else {
          c = Color.fromARGB(255, (c.r * nightDim).round(), (c.g * nightDim).round(), (c.b * nightDim).round());
        }

        if (vis && (t == Tile.floor || t == Tile.road || t == Tile.counter || t == Tile.shelf)) {
          canvas.drawRect(
              Rect.fromLTWH(vx * cellSize.width, vy * cellSize.height, cellSize.width, cellSize.height),
              Paint()..color = const Color(0xFF141414));
        }

        _drawChar(canvas, t.ch, c, vx * cellSize.width, vy * cellSize.height);

        if (vis && state.world.items[my][mx].isNotEmpty) {
          var it = state.world.items[my][mx].last;
          _drawChar(canvas, it.ch, it.color, vx * cellSize.width, vy * cellSize.height);
        }
      }
    }

    // monsters
    for (var m in state.world.monsters) {
      if (m.hp <= 0) continue;
      if (!state.visible.contains(m.y * mapW + m.x)) continue;
      int sx = m.x - camX, sy = m.y - camY;
      if (sx < 0 || sx >= viewW || sy < 0 || sy >= viewH) continue;
      _drawChar(canvas, m.ch, m.color, sx * cellSize.width, sy * cellSize.height);
    }

    // player
    int px = state.player.x - camX, py = state.player.y - camY;
    _drawChar(canvas, '@', const Color(0xFFFFFFFF), px * cellSize.width, py * cellSize.height);

    // look cursor
    if (state.mode == GameMode.look) {
      int lx = state.lookX - camX, ly = state.lookY - camY;
      if (lx >= 0 && lx < viewW && ly >= 0 && ly < viewH) {
        canvas.drawRect(
            Rect.fromLTWH(lx * cellSize.width, ly * cellSize.height, cellSize.width, cellSize.height),
            Paint()..color = const Color(0x44FFFF00)..style = PaintingStyle.fill);
        canvas.drawRect(
            Rect.fromLTWH(lx * cellSize.width, ly * cellSize.height, cellSize.width, cellSize.height),
            Paint()..color = const Color(0xFFFFFF00)..style = PaintingStyle.stroke);
      }
    }

    // UI
    double uiY = viewH * cellSize.height;
    canvas.drawRect(Rect.fromLTWH(0, uiY, size.width, size.height - uiY),
        Paint()..color = const Color(0xFF111111));

    double lh = cellSize.height;
    double y = uiY + 2;
    var p = state.player;

    _drawText(canvas,
        'HP:${p.hp}/${p.maxHp} STA:${p.stamina} STR:${p.str} Lv${p.level} ${state.timeStr} ${state.isNight ? "NIGHT" : "DAY"} T:${state.turnCount} K:${p.kills}',
        const Color(0xFFCCCCCC), 4, y);
    y += lh;
    _drawText(canvas,
        'Hunger:${_survLabel(p.hunger)} Thirst:${_survLabel(p.thirst)} Fatigue:${_survLabel(p.fatigue)} Morale:${p.morale}',
        const Color(0xFFAAAA88), 4, y);
    y += lh;
    _drawText(canvas,
        'Wpn:[${p.weapon?.name ?? "fists"}] Armor:[${p.armor?.name ?? "none"}]',
        const Color(0xFF8888CC), 4, y);
    y += lh;

    int msgCount = min(3, state.log.messages.length);
    for (int i = state.log.messages.length - msgCount; i < state.log.messages.length; i++) {
      var (msg, mc) = state.log.messages[i];
      _drawText(canvas, msg, mc, 4, y);
      y += lh;
    }
  }

  String _survLabel(int v) {
    if (v < 100) return 'OK';
    if (v < 300) return 'Peckish';
    if (v < 500) return 'Hungry';
    if (v < 700) return 'V.Hungry';
    if (v < 900) return 'Starving';
    return 'DYING';
  }

  void _drawTitle(Canvas canvas, Size size) {
    canvas.drawRect(Rect.fromLTWH(0, 0, size.width, size.height), Paint()..color = const Color(0xFF000000));
    double cx = size.width / 2, y = size.height * 0.12;
    _drawTextCentered(canvas, 'C A T A C L Y S M', const Color(0xFF00FF00), cx, y, 24);
    y += 36;
    _drawTextCentered(canvas, 'Dark Days Ahead', const Color(0xFF00CC00), cx, y, 18);
    y += 30;
    _drawTextCentered(canvas, '- Flutter Edition -', const Color(0xFF008800), cx, y, 14);
    y += 50;
    const help = [
      'Arrow / WASD - Move & Attack',
      'Q/E/Z/C - Diagonal move',
      'G - Pick up items',
      'I - Inventory (E=use, D=drop)',
      'C - Crafting',
      'R - Rest (recover HP/stamina)',
      'X - Look mode',
      '. - Wait',
      '',
      'Survive the zombie apocalypse.',
      'Find food, water, weapons.',
      'Craft tools. Explore buildings.',
      '',
      'Press ENTER or SPACE to begin',
    ];
    for (var line in help) {
      _drawTextCentered(canvas, line, const Color(0xFFAAAAAA), cx, y, 13);
      y += 20;
    }
  }

  void _drawChar(Canvas canvas, String ch, Color color, double x, double y) {
    final tp = TextPainter(
      text: TextSpan(text: ch, style: TextStyle(
          fontFamily: 'Courier New', fontSize: cellSize.height - 1, color: color, fontWeight: FontWeight.bold)),
      textDirection: TextDirection.ltr,
    )..layout();
    tp.paint(canvas, Offset(x + (cellSize.width - tp.width) / 2, y));
  }

  void _drawText(Canvas canvas, String text, Color color, double x, double y) {
    final tp = TextPainter(
      text: TextSpan(text: text, style: TextStyle(fontFamily: 'Courier New', fontSize: 12, color: color, fontWeight: FontWeight.w500)),
      textDirection: TextDirection.ltr,
    )..layout();
    tp.paint(canvas, Offset(x, y));
  }

  void _drawTextCentered(Canvas canvas, String text, Color color, double cx, double y, double fontSize) {
    final tp = TextPainter(
      text: TextSpan(text: text, style: TextStyle(fontFamily: 'Courier New', fontSize: fontSize, color: color)),
      textDirection: TextDirection.ltr,
    )..layout();
    tp.paint(canvas, Offset(cx - tp.width / 2, y));
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => true;
}

// ─── Overlay painters ───────────────────────────────────────────────

class InventoryOverlay extends CustomPainter {
  final GameState state;
  InventoryOverlay(this.state);

  @override
  void paint(Canvas canvas, Size size) {
    canvas.drawRect(Rect.fromLTWH(0, 0, size.width, size.height), Paint()..color = const Color(0xDD000000));
    double y = 20;
    _text(canvas, 'INVENTORY (E=Use/Equip, D=Drop, ESC=Close)', const Color(0xFFFFFF00), 20, y);
    y += 24;
    var inv = state.player.inventory;
    if (inv.isEmpty) _text(canvas, 'Empty', const Color(0xFF888888), 30, y);
    for (int i = 0; i < inv.length; i++) {
      var item = inv[i];
      bool selected = i == state.invCursor;
      Color c = selected ? const Color(0xFFFFFF00) : item.color;
      String prefix = selected ? '> ' : '  ';
      String equipped = '';
      if (item == state.player.weapon) equipped = ' [WIELDED]';
      if (item == state.player.armor) equipped = ' [WORN]';
      String info = '';
      if (item.damage > 0) info += ' (dmg:${item.damage})';
      if (item.armor > 0) info += ' (armor:${item.armor})';
      if (item.nutrition > 0) info += ' (food:${item.nutrition})';
      if (item.quench > 0) info += ' (drink:${item.quench})';
      if (item.charges > 1) info += ' [${item.charges}]';
      _text(canvas, '$prefix${item.ch} ${item.name}$equipped$info', c, 20, y);
      y += 18;
      if (y > size.height - 40) break;
    }
  }

  void _text(Canvas canvas, String text, Color c, double x, double y) {
    final tp = TextPainter(
      text: TextSpan(text: text, style: TextStyle(fontFamily: 'Courier New', fontSize: 13, color: c)),
      textDirection: TextDirection.ltr,
    )..layout();
    tp.paint(canvas, Offset(x, y));
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => true;
}

class CraftingOverlay extends CustomPainter {
  final GameState state;
  CraftingOverlay(this.state);

  @override
  void paint(Canvas canvas, Size size) {
    canvas.drawRect(Rect.fromLTWH(0, 0, size.width, size.height), Paint()..color = const Color(0xDD000000));
    double y = 20;
    _text(canvas, 'CRAFTING (ENTER=Craft, ESC=Close)', const Color(0xFFFFFF00), 20, y);
    y += 24;
    var recipes = recipeDB();
    for (int i = 0; i < recipes.length; i++) {
      var r = recipes[i];
      bool selected = i == state.craftCursor;
      bool can = state.canCraft(r);
      Color c = selected ? const Color(0xFFFFFF00) : can ? const Color(0xFF00FF00) : const Color(0xFF666666);
      String prefix = selected ? '> ' : '  ';
      String mats = r.materials.entries.map((e) => '${e.value}x ${e.key}').join(', ');
      _text(canvas, '$prefix${r.name} [$mats] (${r.turns} turns)', c, 20, y);
      y += 18;
    }
  }

  void _text(Canvas canvas, String text, Color c, double x, double y) {
    final tp = TextPainter(
      text: TextSpan(text: text, style: TextStyle(fontFamily: 'Courier New', fontSize: 13, color: c)),
      textDirection: TextDirection.ltr,
    )..layout();
    tp.paint(canvas, Offset(x, y));
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => true;
}

// ─── Game Widget ────────────────────────────────────────────────────

class GameScreen extends StatefulWidget {
  const GameScreen({super.key});
  @override
  State<GameScreen> createState() => _GameScreenState();
}

class _GameScreenState extends State<GameScreen> {
  final GameState _gs = GameState();
  final FocusNode _focus = FocusNode();

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _focus.requestFocus());
  }

  void _handleKey(KeyEvent event) {
    if (event is! KeyDownEvent && event is! KeyRepeatEvent) return;
    setState(() => _processKey(event.logicalKey));
  }

  void _processKey(LogicalKeyboardKey k) {
    switch (_gs.mode) {
      case GameMode.title:
        if (k == LogicalKeyboardKey.enter || k == LogicalKeyboardKey.space) _gs.newGame();
      case GameMode.dead:
        if (k == LogicalKeyboardKey.enter) _gs.mode = GameMode.title;
      case GameMode.playing:
        _playingKey(k);
      case GameMode.inventory:
        _inventoryKey(k);
      case GameMode.crafting:
        _craftingKey(k);
      case GameMode.look:
        _lookKey(k);
    }
  }

  void _playingKey(LogicalKeyboardKey k) {
    if (k == LogicalKeyboardKey.arrowUp || k == LogicalKeyboardKey.keyW) _gs.movePlayer(0, -1);
    else if (k == LogicalKeyboardKey.arrowDown || k == LogicalKeyboardKey.keyS) _gs.movePlayer(0, 1);
    else if (k == LogicalKeyboardKey.arrowLeft || k == LogicalKeyboardKey.keyA) _gs.movePlayer(-1, 0);
    else if (k == LogicalKeyboardKey.arrowRight || k == LogicalKeyboardKey.keyD) _gs.movePlayer(1, 0);
    else if (k == LogicalKeyboardKey.keyQ) _gs.movePlayer(-1, -1);
    else if (k == LogicalKeyboardKey.keyE) _gs.movePlayer(1, -1);
    else if (k == LogicalKeyboardKey.keyZ) _gs.movePlayer(-1, 1);
    else if (k == LogicalKeyboardKey.keyX) {
      _gs.lookX = _gs.player.x;
      _gs.lookY = _gs.player.y;
      _gs.mode = GameMode.look;
      _gs.log.add('Look mode. Arrows to move cursor. ESC to exit.');
    } else if (k == LogicalKeyboardKey.keyG) _gs.pickupItems();
    else if (k == LogicalKeyboardKey.keyI) { _gs.invCursor = 0; _gs.mode = GameMode.inventory; }
    else if (k == LogicalKeyboardKey.keyC) { _gs.craftCursor = 0; _gs.mode = GameMode.crafting; }
    else if (k == LogicalKeyboardKey.keyR) _gs.rest();
    else if (k == LogicalKeyboardKey.period || k == LogicalKeyboardKey.numpad5) _gs.doWait();
  }

  void _inventoryKey(LogicalKeyboardKey k) {
    if (k == LogicalKeyboardKey.escape || k == LogicalKeyboardKey.keyI) _gs.mode = GameMode.playing;
    else if (k == LogicalKeyboardKey.arrowUp || k == LogicalKeyboardKey.keyW) _gs.invCursor = max(0, _gs.invCursor - 1);
    else if (k == LogicalKeyboardKey.arrowDown || k == LogicalKeyboardKey.keyS) _gs.invCursor = min(_gs.player.inventory.length - 1, _gs.invCursor + 1);
    else if (k == LogicalKeyboardKey.keyE || k == LogicalKeyboardKey.enter) {
      _gs.useItem(_gs.invCursor);
      _gs.invCursor = _gs.invCursor.clamp(0, max(0, _gs.player.inventory.length - 1));
    } else if (k == LogicalKeyboardKey.keyD) {
      _gs.dropItem(_gs.invCursor);
      _gs.invCursor = _gs.invCursor.clamp(0, max(0, _gs.player.inventory.length - 1));
    }
  }

  void _craftingKey(LogicalKeyboardKey k) {
    var recipes = recipeDB();
    if (k == LogicalKeyboardKey.escape || k == LogicalKeyboardKey.keyC) _gs.mode = GameMode.playing;
    else if (k == LogicalKeyboardKey.arrowUp) _gs.craftCursor = max(0, _gs.craftCursor - 1);
    else if (k == LogicalKeyboardKey.arrowDown) _gs.craftCursor = min(recipes.length - 1, _gs.craftCursor + 1);
    else if (k == LogicalKeyboardKey.enter) {
      if (_gs.craftCursor < recipes.length) _gs.craft(recipes[_gs.craftCursor]);
    }
  }

  void _lookKey(LogicalKeyboardKey k) {
    if (k == LogicalKeyboardKey.escape || k == LogicalKeyboardKey.keyX) {
      _gs.mode = GameMode.playing;
    } else {
      int dx = 0, dy = 0;
      if (k == LogicalKeyboardKey.arrowUp || k == LogicalKeyboardKey.keyW) dy = -1;
      if (k == LogicalKeyboardKey.arrowDown || k == LogicalKeyboardKey.keyS) dy = 1;
      if (k == LogicalKeyboardKey.arrowLeft || k == LogicalKeyboardKey.keyA) dx = -1;
      if (k == LogicalKeyboardKey.arrowRight || k == LogicalKeyboardKey.keyD) dx = 1;
      _gs.lookX = (_gs.lookX + dx).clamp(0, mapW - 1);
      _gs.lookY = (_gs.lookY + dy).clamp(0, mapH - 1);
      int key = _gs.lookY * mapW + _gs.lookX;
      if (_gs.visible.contains(key)) {
        var t = _gs.world.tiles[_gs.lookY][_gs.lookX];
        String desc = 'You see: ${t.name}';
        var mon = _gs.world.monsters.cast<Monster?>().firstWhere(
            (m) => m!.hp > 0 && m.x == _gs.lookX && m.y == _gs.lookY, orElse: () => null);
        if (mon != null) desc += ' | ${mon.name} (HP:${mon.hp}/${mon.maxHp})';
        var items = _gs.world.items[_gs.lookY][_gs.lookX];
        if (items.isNotEmpty) desc += ' | Items: ${items.map((i) => i.name).join(", ")}';
        _gs.log.add(desc, const Color(0xFF88CCFF));
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.black,
      body: KeyboardListener(
        focusNode: _focus,
        autofocus: true,
        onKeyEvent: _handleKey,
        child: GestureDetector(
          onTap: () => _focus.requestFocus(),
          child: LayoutBuilder(builder: (ctx, constraints) {
            double cw = 11, ch = 18;
            if (constraints.maxWidth < 600) { cw = 8; ch = 14; }
            return Stack(
              children: [
                CustomPaint(
                  size: Size(constraints.maxWidth, constraints.maxHeight),
                  painter: GamePainter(_gs, Size(cw, ch)),
                ),
                if (_gs.mode == GameMode.inventory)
                  CustomPaint(
                    size: Size(constraints.maxWidth, constraints.maxHeight),
                    painter: InventoryOverlay(_gs),
                  ),
                if (_gs.mode == GameMode.crafting)
                  CustomPaint(
                    size: Size(constraints.maxWidth, constraints.maxHeight),
                    painter: CraftingOverlay(_gs),
                  ),
                if (_gs.mode == GameMode.playing) _buildMobileControls(),
              ],
            );
          }),
        ),
      ),
    );
  }

  Widget _buildMobileControls() {
    return Positioned(
      right: 8,
      bottom: 120,
      child: Column(
        children: [
          _mBtn('UP', () => setState(() => _gs.movePlayer(0, -1))),
          Row(mainAxisSize: MainAxisSize.min, children: [
            _mBtn('LT', () => setState(() => _gs.movePlayer(-1, 0))),
            const SizedBox(width: 4),
            _mBtn('..', () => setState(() => _gs.doWait())),
            const SizedBox(width: 4),
            _mBtn('RT', () => setState(() => _gs.movePlayer(1, 0))),
          ]),
          _mBtn('DN', () => setState(() => _gs.movePlayer(0, 1))),
          const SizedBox(height: 8),
          Row(mainAxisSize: MainAxisSize.min, children: [
            _mBtn('G', () => setState(() => _gs.pickupItems()), w: 36),
            const SizedBox(width: 4),
            _mBtn('I', () => setState(() { _gs.invCursor = 0; _gs.mode = GameMode.inventory; }), w: 36),
            const SizedBox(width: 4),
            _mBtn('C', () => setState(() { _gs.craftCursor = 0; _gs.mode = GameMode.crafting; }), w: 36),
            const SizedBox(width: 4),
            _mBtn('R', () => setState(() => _gs.rest()), w: 36),
          ]),
        ],
      ),
    );
  }

  Widget _mBtn(String label, VoidCallback onTap, {double w = 44}) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        width: w, height: 40,
        margin: const EdgeInsets.all(1),
        decoration: BoxDecoration(
          color: const Color(0x44FFFFFF),
          borderRadius: BorderRadius.circular(6),
          border: Border.all(color: const Color(0x66FFFFFF)),
        ),
        child: Center(child: Text(label, style: const TextStyle(color: Colors.white, fontSize: 14, fontWeight: FontWeight.bold))),
      ),
    );
  }

  @override
  void dispose() { _focus.dispose(); super.dispose(); }
}
