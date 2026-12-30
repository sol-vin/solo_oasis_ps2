# AUTO-GENERATED COV1 ROOM OVERLAY: [R09] satan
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
      SoloOasis::Rooms::SATAN,
      "r09_satan",
      Vector3.new(8.125_f32, -9.5_f32, 0.0_f32),
      -1.5708_f32,
      SoloOasis::Rooms::NONE,
      true,
      "music.cas",
      true
    )
  end

  def enter
    add_sprite("sp00.cbt", 0.0_f32, -10.84557_f32, 0.0_f32, 3.0_f32, 2.0_f32, SoloOasis::Config::BILLBOARD_MODE_Y_LOCKED, 0.0_f32, 0.5_f32, 6.0_f32, SoloOasis::Config::MAX_ALPHA_U8_I32)
    add_sprite("sp01.cbt", 1.49965_f32, -12.25245_f32, 0.04041_f32, 0.215_f32, 0.585_f32, SoloOasis::Config::BILLBOARD_MODE_Y_LOCKED, 0.0_f32, 0.0_f32, 0.0_f32, SoloOasis::Config::MAX_ALPHA_U8_I32)
    add_sprite("sp01.cbt", -1.20433_f32, -12.25896_f32, 0.0445_f32, 0.215_f32, 0.585_f32, SoloOasis::Config::BILLBOARD_MODE_Y_LOCKED, 0.0_f32, 0.0_f32, 0.0_f32, SoloOasis::Config::MAX_ALPHA_U8_I32)
    add_sprite("sp01.cbt", -0.16934_f32, -12.25896_f32, 1.51802_f32, 0.215_f32, 0.585_f32, SoloOasis::Config::BILLBOARD_MODE_Y_LOCKED, 0.0_f32, 0.0_f32, 0.0_f32, SoloOasis::Config::MAX_ALPHA_U8_I32)
    add_sprite("sp01.cbt", -0.45883_f32, -12.25896_f32, -1.34602_f32, 0.215_f32, 0.585_f32, SoloOasis::Config::BILLBOARD_MODE_Y_LOCKED, 0.0_f32, 0.0_f32, 0.0_f32, SoloOasis::Config::MAX_ALPHA_U8_I32)
    add_sprite("sp01.cbt", 1.33169_f32, -12.2547_f32, 0.85829_f32, 0.215_f32, 0.585_f32, SoloOasis::Config::BILLBOARD_MODE_Y_LOCKED, -0.74646_f32, 0.0_f32, 0.0_f32, SoloOasis::Config::MAX_ALPHA_U8_I32)
    add_sprite("sp01.cbt", -0.0413_f32, -12.25896_f32, -1.46642_f32, 0.215_f32, 0.585_f32, SoloOasis::Config::BILLBOARD_MODE_Y_LOCKED, -0.74646_f32, 0.0_f32, 0.0_f32, SoloOasis::Config::MAX_ALPHA_U8_I32)
    add_sprite("sp01.cbt", -0.80882_f32, -12.25896_f32, 1.15199_f32, 0.215_f32, 0.585_f32, SoloOasis::Config::BILLBOARD_MODE_Y_LOCKED, -0.74646_f32, 0.0_f32, 0.0_f32, SoloOasis::Config::MAX_ALPHA_U8_I32)
    add_sprite("sp01.cbt", 1.17355_f32, -12.25896_f32, -0.9827_f32, 0.215_f32, 0.585_f32, SoloOasis::Config::BILLBOARD_MODE_Y_LOCKED, -0.74646_f32, 0.0_f32, 0.0_f32, SoloOasis::Config::MAX_ALPHA_U8_I32)
    start_music!
    debug_puts "[ROOM] MOUNTED R09 satan"
  end

  def on_exit : Nil
    debug_puts "[ROOM] UNLOADED R09 satan"
    nil
  end
end

Citrine.export_overlay(RoomScene, SoloOasis::GameState)
