# AUTO-GENERATED COV1 ROOM OVERLAY: [R17] ready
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
      SoloOasis::Rooms::READY,
      "r17_ready",
      Vector3.new(8.125_f32, -9.5_f32, 0.0_f32),
      -1.5708_f32,
      SoloOasis::Rooms::NONE,
      true,
      "music.cas",
      true
    )
  end

  def enter
    add_footstep("fs0.vag")
    add_sprite("sp00.cbt", -8.63165_f32, -7.43591_f32, 1.58911_f32, 6.4_f32, 3.4_f32, SoloOasis::Config::BILLBOARD_MODE_FULL_VIEW, 0.0_f32, 0.5_f32, 3.5_f32, SoloOasis::Config::MAX_ALPHA_U8_I32)
    add_sprite("sp01.cbt", 2.42388_f32, -10.33242_f32, -7.52312_f32, 6.4_f32, 1.65_f32, SoloOasis::Config::BILLBOARD_MODE_FULL_VIEW, 0.0_f32, 0.5_f32, 5.2_f32, SoloOasis::Config::MAX_ALPHA_U8_I32)
    add_sprite("sp02.cbt", -3.55251_f32, -5.00048_f32, -4.42784_f32, 6.4_f32, 4.3_f32, SoloOasis::Config::BILLBOARD_MODE_FULL_VIEW, 0.0_f32, 0.5_f32, 6.9_f32, SoloOasis::Config::MAX_ALPHA_U8_I32)
    add_sprite("sp03.cbt", -0.36548_f32, -4.88636_f32, 7.74425_f32, 6.4_f32, 1.6_f32, SoloOasis::Config::BILLBOARD_MODE_FULL_VIEW, 0.0_f32, 0.5_f32, 4.1_f32, SoloOasis::Config::MAX_ALPHA_U8_I32)
    add_sprite("sp04.cbt", -7.12274_f32, -10.33242_f32, 7.74425_f32, 6.4_f32, 3.9_f32, SoloOasis::Config::BILLBOARD_MODE_FULL_VIEW, 0.0_f32, 0.5_f32, 5.8_f32, SoloOasis::Config::MAX_ALPHA_U8_I32)
    add_sprite("sp05.cbt", 5.70069_f32, -7.41831_f32, 7.74425_f32, 6.4_f32, 2.6_f32, SoloOasis::Config::BILLBOARD_MODE_FULL_VIEW, 0.0_f32, 0.5_f32, 7.5_f32, SoloOasis::Config::MAX_ALPHA_U8_I32)
    add_sprite("sp06.cbt", 3.54078_f32, -1.99681_f32, 0.53905_f32, 6.4_f32, 3.05_f32, SoloOasis::Config::BILLBOARD_MODE_FULL_VIEW, 0.0_f32, 0.5_f32, 4.7_f32, SoloOasis::Config::MAX_ALPHA_U8_I32)
    add_sprite("sp07.cbt", 7.18467_f32, -5.22368_f32, 0.53905_f32, 6.4_f32, 3.75_f32, SoloOasis::Config::BILLBOARD_MODE_FULL_VIEW, 0.0_f32, 0.5_f32, 6.4_f32, SoloOasis::Config::MAX_ALPHA_U8_I32)
    add_sprite("sp08.cbt", 7.18467_f32, -8.17614_f32, 0.53905_f32, 6.4_f32, 3.35_f32, SoloOasis::Config::BILLBOARD_MODE_FULL_VIEW, 0.0_f32, 0.5_f32, 3.6_f32, SoloOasis::Config::MAX_ALPHA_U8_I32)
    add_sprite("sp09.cbt", -0.14788_f32, 6.71529_f32, 0.53905_f32, 6.4_f32, 3.3_f32, SoloOasis::Config::BILLBOARD_MODE_FULL_VIEW, 0.0_f32, 0.5_f32, 5.3_f32, SoloOasis::Config::MAX_ALPHA_U8_I32)
    add_sprite("sp10.cbt", -9.12565_f32, -5.22368_f32, -9.3607_f32, 6.4_f32, 3.95_f32, SoloOasis::Config::BILLBOARD_MODE_FULL_VIEW, 0.0_f32, 0.5_f32, 7.0_f32, SoloOasis::Config::MAX_ALPHA_U8_I32)
    add_sprite("sp11.cbt", 7.18467_f32, 1.18705_f32, 7.21789_f32, 6.4_f32, 2.55_f32, SoloOasis::Config::BILLBOARD_MODE_FULL_VIEW, 0.0_f32, 0.5_f32, 4.2_f32, SoloOasis::Config::MAX_ALPHA_U8_I32)
    add_sprite("sp12.cbt", 1.18102_f32, -10.45494_f32, 0.53905_f32, 12.8_f32, 1.45_f32, SoloOasis::Config::BILLBOARD_MODE_FULL_VIEW, 0.0_f32, 0.5_f32, 5.9_f32, SoloOasis::Config::MAX_ALPHA_U8_I32)
    start_music!
    debug_puts "[ROOM] MOUNTED R17 ready"
  end

  def on_exit : Nil
    debug_puts "[ROOM] UNLOADED R17 ready"
    nil
  end
end

Citrine.export_overlay(RoomScene, SoloOasis::GameState)
