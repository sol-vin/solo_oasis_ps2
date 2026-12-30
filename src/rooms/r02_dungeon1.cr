# AUTO-GENERATED COV1 ROOM OVERLAY: [R02] dungeon1
# Single-room residency: unloaded completely from PS2 RAM, GS VRAM, & SPU2 RAM on transition.

require "citrine"
require "citrine/overlay"
require "../shared/constants"
require "../shared/palette"
require "../shared/room_registry"
require "../shared/ipc"
require "../shared/room_base"
require "../logic/r02_dungeon1_logic"

class RoomScene < SoloOasis::RoomBase
  @logic : SoloOasis::Dungeon1Logic?

  def initialize(state : SoloOasis::GameState)
    super(
      state,
      SoloOasis::Rooms::DUNGEON_1,
      "r02_dungeon1",
      Vector3.new(8.125_f32, -9.5_f32, 0.0_f32),
      -1.5708_f32,
      SoloOasis::Rooms::NONE,
      true,
      "music.cas",
      true
    )
    @logic = nil
  end

  def enter
    load_room_font!(true)
    add_sprite("sp00.cbt", 0.0_f32, -9.6_f32, 0.0_f32, 1.0_f32, 2.5_f32, SoloOasis::Config::BILLBOARD_MODE_Y_LOCKED, 0.0_f32, 0.0_f32, 0.0_f32, SoloOasis::Config::MAX_ALPHA_U8_I32)
    add_zone(SoloOasis::WorldIds::ZONE_TRIGGER_BASE, "ov0.cbt", "", "", "", "", 0.5_f32, 147, 30, 346, 174, 180, 110, 280, 220, 120, 180, 400, 100, 16, TextAlign::Center, false)
    lg = SoloOasis::Dungeon1Logic.new(self)
    lg.register_weapon(SoloOasis::Dungeon1Items::PROP_CURSED_WEAPON_FIRST)
    lg.register_weapon(SoloOasis::Dungeon1Items::PROP_CURSED_WEAPON_FIRST + 1)
    lg.register_weapon(SoloOasis::Dungeon1Items::PROP_CURSED_WEAPON_FIRST + 2)
    lg.register_weapon(SoloOasis::Dungeon1Items::PROP_CURSED_WEAPON_FIRST + 3)
    lg.register_weapon(SoloOasis::Dungeon1Items::PROP_CURSED_WEAPON_FIRST + 4)
    lg.register_weapon(SoloOasis::Dungeon1Items::PROP_CURSED_WEAPON_FIRST + 5)
    lg.register_weapon(SoloOasis::Dungeon1Items::PROP_CURSED_WEAPON_FIRST + 6)
    lg.register_weapon(SoloOasis::Dungeon1Items::PROP_CURSED_WEAPON_FIRST + 7)
    lg.register_weapon(SoloOasis::Dungeon1Items::PROP_CURSED_WEAPON_FIRST + 8)
    lg.register_weapon(SoloOasis::Dungeon1Items::PROP_CURSED_WEAPON_FIRST + 9)
    lg.register_weapon(SoloOasis::Dungeon1Items::PROP_CURSED_WEAPON_FIRST + 10)
    lg.register_weapon(SoloOasis::Dungeon1Items::PROP_CURSED_WEAPON_FIRST + 11)
    lg.register_weapon(SoloOasis::Dungeon1Items::PROP_CURSED_WEAPON_FIRST + 12)
    lg.register_weapon(SoloOasis::Dungeon1Items::PROP_CURSED_WEAPON_FIRST + 13)
    lg.register_weapon(SoloOasis::Dungeon1Items::PROP_CURSED_WEAPON_FIRST + 14)
    lg.register_weapon(SoloOasis::Dungeon1Items::PROP_CURSED_WEAPON_FIRST + 15)
    lg.register_weapon(SoloOasis::Dungeon1Items::PROP_CURSED_WEAPON_FIRST + 16)
    lg.register_weapon(SoloOasis::Dungeon1Items::PROP_CURSED_WEAPON_FIRST + 17)
    lg.register_weapon(SoloOasis::Dungeon1Items::PROP_CURSED_WEAPON_FIRST + 18)
    lg.register_weapon(SoloOasis::Dungeon1Items::PROP_CURSED_WEAPON_FIRST + 19)
    lg.register_weapon(SoloOasis::Dungeon1Items::PROP_CURSED_WEAPON_FIRST + 20)
    lg.register_weapon(SoloOasis::Dungeon1Items::PROP_CURSED_WEAPON_FIRST + 21)
    lg.register_weapon(SoloOasis::Dungeon1Items::PROP_CURSED_WEAPON_FIRST + 22)
    lg.register_weapon(SoloOasis::Dungeon1Items::PROP_CURSED_WEAPON_FIRST + 23)
    lg.register_weapon(SoloOasis::Dungeon1Items::PROP_CURSED_WEAPON_FIRST + 24)
    lg.register_weapon(SoloOasis::Dungeon1Items::PROP_CURSED_WEAPON_FIRST + 25)
    lg.register_weapon(SoloOasis::Dungeon1Items::PROP_CURSED_WEAPON_FIRST + 26)
    lg.register_weapon(SoloOasis::Dungeon1Items::PROP_CURSED_WEAPON_FIRST + 27)
    lg.register_weapon(SoloOasis::Dungeon1Items::PROP_CURSED_WEAPON_FIRST + 28)
    lg.register_weapon(SoloOasis::Dungeon1Items::PROP_CURSED_WEAPON_FIRST + 29)
    lg.register_weapon(SoloOasis::Dungeon1Items::PROP_CURSED_WEAPON_FIRST + 30)
    lg.register_weapon(SoloOasis::Dungeon1Items::PROP_CURSED_WEAPON_FIRST + 31)
    lg.register_weapon(SoloOasis::Dungeon1Items::PROP_CURSED_WEAPON_FIRST + 32)
    lg.register_weapon(SoloOasis::Dungeon1Items::PROP_CURSED_WEAPON_FIRST + 33)
    lg.register_weapon(SoloOasis::Dungeon1Items::PROP_CURSED_WEAPON_FIRST + 34)
    lg.register_weapon(SoloOasis::Dungeon1Items::PROP_CURSED_WEAPON_FIRST + 35)
    lg.register_weapon(SoloOasis::Dungeon1Items::PROP_CURSED_WEAPON_FIRST + 36)
    lg.register_weapon(SoloOasis::Dungeon1Items::PROP_CURSED_WEAPON_FIRST + 37)
    lg.register_weapon(SoloOasis::Dungeon1Items::PROP_CURSED_WEAPON_FIRST + 38)
    lg.register_weapon(SoloOasis::Dungeon1Items::PROP_CURSED_WEAPON_FIRST + 39)
    lg.register_weapon(SoloOasis::Dungeon1Items::PROP_CURSED_WEAPON_FIRST + 40)
    lg.register_weapon(SoloOasis::Dungeon1Items::PROP_CURSED_WEAPON_FIRST + 41)
    lg.register_weapon(SoloOasis::Dungeon1Items::PROP_CURSED_WEAPON_FIRST + 42)
    lg.register_weapon(SoloOasis::Dungeon1Items::PROP_CURSED_WEAPON_FIRST + 43)
    lg.register_weapon(SoloOasis::Dungeon1Items::PROP_CURSED_WEAPON_FIRST + 44)
    lg.register_weapon(SoloOasis::Dungeon1Items::PROP_CURSED_WEAPON_FIRST + 45)
    lg.register_weapon(SoloOasis::Dungeon1Items::PROP_CURSED_WEAPON_FIRST + 46)
    lg.register_weapon(SoloOasis::Dungeon1Items::PROP_CURSED_WEAPON_FIRST + 47)
    lg.register_weapon(SoloOasis::Dungeon1Items::PROP_CURSED_WEAPON_FIRST + 48)
    lg.register_weapon(SoloOasis::Dungeon1Items::PROP_CURSED_WEAPON_FIRST + 49)
    lg.register_weapon(SoloOasis::Dungeon1Items::PROP_CURSED_WEAPON_FIRST + 50)
    lg.register_weapon(SoloOasis::Dungeon1Items::PROP_CURSED_WEAPON_FIRST + 51)
    lg.register_weapon(SoloOasis::Dungeon1Items::PROP_CURSED_WEAPON_FIRST + 52)
    lg.register_weapon(SoloOasis::Dungeon1Items::PROP_CURSED_WEAPON_FIRST + 53)
    lg.register_weapon(SoloOasis::Dungeon1Items::PROP_CURSED_WEAPON_FIRST + 54)
    lg.register_weapon(SoloOasis::Dungeon1Items::PROP_CURSED_WEAPON_FIRST + 55)
    lg.register_weapon(SoloOasis::Dungeon1Items::PROP_CURSED_WEAPON_FIRST + 56)
    lg.register_weapon(SoloOasis::Dungeon1Items::PROP_CURSED_WEAPON_FIRST + 57)
    lg.register_weapon(SoloOasis::Dungeon1Items::PROP_CURSED_WEAPON_FIRST + 58)
    lg.register_weapon(SoloOasis::Dungeon1Items::PROP_CURSED_WEAPON_FIRST + 59)
    lg.register_weapon(SoloOasis::Dungeon1Items::PROP_CURSED_WEAPON_FIRST + 60)
    lg.register_weapon(SoloOasis::Dungeon1Items::PROP_CURSED_WEAPON_FIRST + 61)
    lg.register_weapon(SoloOasis::Dungeon1Items::PROP_CURSED_WEAPON_FIRST + 62)
    lg.register_weapon(SoloOasis::Dungeon1Items::PROP_CURSED_WEAPON_FIRST + 63)
    lg.register_weapon(SoloOasis::Dungeon1Items::PROP_CURSED_WEAPON_FIRST + 64)
    lg.register_weapon(SoloOasis::Dungeon1Items::PROP_CURSED_WEAPON_FIRST + 65)
    lg.register_weapon(SoloOasis::Dungeon1Items::PROP_CURSED_WEAPON_FIRST + 66)
    lg.register_weapon(SoloOasis::Dungeon1Items::PROP_CURSED_WEAPON_FIRST + 67)
    lg.register_weapon(SoloOasis::Dungeon1Items::PROP_CURSED_WEAPON_FIRST + 68)
    lg.register_weapon(SoloOasis::Dungeon1Items::PROP_CURSED_WEAPON_FIRST + 69)
    lg.register_weapon(SoloOasis::Dungeon1Items::PROP_CURSED_WEAPON_FIRST + 70)
    lg.add_eye(0.0_f32, -9.58225_f32, 12.45019_f32, 0.8_f32, 0.8_f32, 0.0_f32)
    lg.add_eye(-4.73949_f32, -7.97803_f32, 12.45019_f32, 0.8_f32, 0.8_f32, 0.0_f32)
    lg.add_eye(0.60174_f32, -11.56473_f32, 12.45019_f32, 0.32_f32, 0.32_f32, 0.0_f32)
    lg.add_eye(-2.06416_f32, -11.50629_f32, 12.45019_f32, 0.24_f32, 0.24_f32, 0.0_f32)
    lg.add_eye(-2.06416_f32, -8.18112_f32, 12.45019_f32, 0.24_f32, 0.24_f32, 0.0_f32)
    lg.add_eye(-0.75947_f32, -6.99327_f32, 12.45019_f32, 0.24_f32, 0.24_f32, 0.0_f32)
    lg.add_eye(-12.43024_f32, -9.58225_f32, 0.20851_f32, 0.8_f32, 0.8_f32, 1.5708_f32)
    lg.add_eye(-12.36931_f32, -7.97803_f32, -4.51295_f32, 0.8_f32, 0.8_f32, 1.5708_f32)
    lg.add_eye(-12.36931_f32, -10.36519_f32, -3.74543_f32, 0.8_f32, 0.8_f32, 1.5708_f32)
    lg.add_eye(-12.3899_f32, -11.56473_f32, 0.80795_f32, 0.32_f32, 0.32_f32, 1.5708_f32)
    lg.add_eye(-12.15755_f32, -11.50629_f32, -1.8478_f32, 0.24_f32, 0.24_f32, 1.5708_f32)
    lg.add_eye(-12.30404_f32, -8.18112_f32, -1.8478_f32, 0.24_f32, 0.24_f32, 1.5708_f32)
    lg.add_eye(-12.27126_f32, -6.99327_f32, -0.54808_f32, 0.24_f32, 0.24_f32, 1.5708_f32)
    lg.add_eye(-0.47543_f32, -9.95544_f32, -12.4516_f32, 0.8_f32, 0.8_f32, 0.0_f32)
    lg.add_eye(4.24602_f32, -8.35121_f32, -12.39066_f32, 0.8_f32, 0.8_f32, 0.0_f32)
    lg.add_eye(3.39149_f32, -10.34059_f32, -12.39066_f32, 0.8_f32, 0.8_f32, 0.0_f32)
    lg.add_eye(-1.07488_f32, -11.93791_f32, -12.41125_f32, 0.32_f32, 0.32_f32, 0.0_f32)
    lg.add_eye(1.58087_f32, -11.87948_f32, -12.1789_f32, 0.24_f32, 0.24_f32, 0.0_f32)
    lg.add_eye(1.58087_f32, -6.3428_f32, -12.3254_f32, 0.24_f32, 0.24_f32, 0.0_f32)
    lg.add_eye(3.29398_f32, -7.26628_f32, -12.3254_f32, 0.24_f32, 0.24_f32, 0.0_f32)
    lg.add_eye(0.28115_f32, -7.36645_f32, -12.29262_f32, 0.24_f32, 0.24_f32, 0.0_f32)
    lg.add_eye(12.48741_f32, -8.41862_f32, 1.7736_f32, 0.8_f32, 0.8_f32, -1.5708_f32)
    lg.add_eye(12.42648_f32, -9.02719_f32, 3.50909_f32, 0.48_f32, 0.48_f32, -1.5708_f32)
    lg.add_eye(12.42648_f32, -10.34059_f32, 3.59202_f32, 0.8_f32, 0.8_f32, -1.5708_f32)
    lg.add_eye(12.44706_f32, -9.69903_f32, -0.87435_f32, 0.32_f32, 0.32_f32, -1.5708_f32)
    lg.add_eye(12.21472_f32, -10.42441_f32, 0.67898_f32, 0.24_f32, 0.24_f32, -1.5708_f32)
    lg.add_eye(12.36121_f32, -6.3428_f32, 1.7814_f32, 0.24_f32, 0.24_f32, -1.5708_f32)
    lg.add_eye(12.36121_f32, -7.26628_f32, 3.4945_f32, 0.24_f32, 0.24_f32, -1.5708_f32)
    lg.add_eye(12.32842_f32, -7.36645_f32, 0.48168_f32, 0.24_f32, 0.24_f32, -1.5708_f32)
    @logic = lg
    start_music!
    debug_puts "[ROOM] MOUNTED R02 dungeon1"
  end

  def update_room(dt : Float32) : Nil
    if lg = @logic
      lg.step(dt)
    end
    nil
  end

  def draw_3d_extra : Nil
    if lg = @logic
      lg.draw_3d_extra
    end
    nil
  end

  def draw_2d_before_hud : Nil
    if lg = @logic
      lg.draw_2d_extra
    end
    nil
  end

  def on_exit : Nil
    if lg = @logic
      lg.on_exit
    end
    @logic = nil
    debug_puts "[ROOM] UNLOADED R02 dungeon1"
    nil
  end
end

Citrine.export_overlay(RoomScene, SoloOasis::GameState)
