# AUTO-GENERATED COV1 ROOM OVERLAY: [R02] dungeon1
# Single-room residency: unloaded completely from PS2 RAM, GS VRAM, & SPU2 RAM on transition.

require "citrine"
require "citrine/overlay"
require "../shared/ipc"
require "../shared/room_base"
require "../gameplay/hub_and_beef"

class RoomScene < SoloOasis::RoomBase
  @logic : SoloOasis::Dungeon1Logic?

  def initialize(state : SoloOasis::GameState)
    super(
      state,
      2,
      "r02_dungeon1",
      Vector3.new(8.125_f32, -9.5_f32, 0.0_f32),
      -1.5708_f32,
      -1,
      true,
      "music.cas",
      true
    )
    @logic = nil
  end

  def enter
    load_room_font!(true)
    add_sprite("sp00.cbt", 0.0_f32, -9.6_f32, 0.0_f32, 1.0_f32, 2.5_f32, 2, 0.0_f32, 0.0_f32, 0.0_f32, 255)
    add_zone(10, "ov0.cbt", "", "", "", "", 0.5_f32, 147, 30, 346, 174, 180, 110, 280, 220, 120, 180, 400, 100, 16, 1, false)
    lg = SoloOasis::Dungeon1Logic.new(self)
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
