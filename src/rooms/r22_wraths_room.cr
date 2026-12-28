# AUTO-GENERATED COV1 ROOM OVERLAY: [R22] wraths_room
# Single-room residency: unloaded completely from PS2 RAM, GS VRAM, & SPU2 RAM on transition.

require "citrine"
require "citrine/overlay"
require "../shared/ipc"
require "../shared/room_base"

class RoomScene < SoloOasis::RoomBase
  def initialize(state : SoloOasis::GameState)
    super(
      state,
      22,
      "r22_wraths_room",
      Vector3.new(3.25_f32, 0.5_f32, 0.0_f32),
      -1.5708_f32,
      -1,
      true,
      "music.cas",
      true
    )
  end

  def enter
    load_room_font!(true)
    add_sprite("sp00.cbt", -4.92615_f32, -1.48117_f32, 0.0_f32, 10.125_f32, 2.025_f32, 0, 1.5708_f32, 0.0_f32, 0.0_f32, 255)
    add_sprite("sp01.cbt", 0.1128_f32, -2.08105_f32, 2.23612_f32, 0.82012_f32, 0.82012_f32, 2, -3.14159_f32, 0.0_f32, 0.0_f32, 255)
    add_sprite("sp02.cbt", -0.28588_f32, -2.08105_f32, -2.59322_f32, 0.43139_f32, 0.72171_f32, 2, -3.14159_f32, 0.0_f32, 0.0_f32, 255)
    add_sprite("sp03.cbt", 3.23203_f32, -2.08105_f32, -3.08638_f32, 0.31329_f32, 0.25096_f32, 2, -3.14159_f32, 0.0_f32, 0.0_f32, 255)
    add_sprite("sp04.cbt", 3.06768_f32, -2.08105_f32, 3.59164_f32, 0.62986_f32, 0.72007_f32, 2, -3.14159_f32, 0.0_f32, 0.0_f32, 255)
    add_sprite("wr_l.cbt", -2.49944_f32, -1.48117_f32, 2.8755_f32, 4.374_f32, 2.025_f32, 0, 1.5708_f32, 0.0_f32, 0.0_f32, 255)
    add_sprite("wr_c.cbt", -2.49944_f32, -1.48117_f32, -0.324_f32, 2.025_f32, 2.025_f32, 0, 1.5708_f32, 0.0_f32, 0.0_f32, 255)
    add_sprite("wr_r.cbt", -2.49944_f32, -1.48117_f32, -3.1995_f32, 3.726_f32, 2.025_f32, 0, 1.5708_f32, 0.0_f32, 0.0_f32, 255)
    add_zone(10, "", "", "Rest In Peace\nWrath\nJune 27/2026", "", "", 1.0_f32, 180, 110, 280, 220, 180, 110, 280, 220, 220, 316, 200, 68, 16, 1, false)
    start_music!
    debug_puts "[ROOM] MOUNTED R22 wraths_room"
  end

  def on_exit : Nil
    debug_puts "[ROOM] UNLOADED R22 wraths_room"
    nil
  end
end

Citrine.export_overlay(RoomScene, SoloOasis::GameState)
