# AUTO-GENERATED COV1 ROOM OVERLAY: [R28] train
# Single-room residency: unloaded completely from PS2 RAM, GS VRAM, & SPU2 RAM on transition.

require "citrine"
require "citrine/overlay"
require "../shared/constants"
require "../shared/palette"
require "../shared/room_registry"
require "../shared/ipc"
require "../shared/room_base"

class RoomScene < SoloOasis::RoomBase
  def initialize(state : SoloOasis::GameState)
    super(
      state,
      SoloOasis::Rooms::TRAIN,
      "r28_train",
      Vector3.new(8.125_f32, -4.0725_f32, 0.0_f32),
      -1.5708_f32,
      SoloOasis::Rooms::NONE,
      true,
      "music.cas",
      true
    )
  end

  def enter
    add_sprite("sp00.cbt", 0.0_f32, -5.37753_f32, 0.0_f32, 10.55_f32, 5.6_f32, SoloOasis::Config::BILLBOARD_MODE_Y_LOCKED, 0.0_f32, 0.0_f32, 0.0_f32, SoloOasis::Config::MAX_ALPHA_U8_I32)
    add_zone(SoloOasis::WorldIds::ZONE_TRIGGER_BASE, "ov0.cbt", "", "", "", "", 0.5_f32, 195, 264, 250, 173, 180, 110, 280, 220, 120, 180, 400, 100, 16, TextAlign::Center, false)
    start_music!
    debug_puts "[ROOM] MOUNTED R28 train"
  end

  def on_exit : Nil
    debug_puts "[ROOM] UNLOADED R28 train"
    nil
  end
end

Citrine.export_overlay(RoomScene, SoloOasis::GameState)
