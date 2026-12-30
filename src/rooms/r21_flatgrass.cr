# AUTO-GENERATED COV1 ROOM OVERLAY: [R21] flatgrass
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
      SoloOasis::Rooms::FLATGRASS,
      "r21_flatgrass",
      Vector3.new(8.125_f32, -9.5_f32, 0.0_f32),
      -1.5708_f32,
      SoloOasis::Rooms::NONE,
      true,
      "music.cas",
      true
    )
  end

  def enter
    @clear_color = SoloOasis::Palette::FLATGRASS_FOG_WHITE
    enable_fog!(SoloOasis::Palette::FLATGRASS_FOG_WHITE, SoloOasis::FlatgrassItems::FOG_START_DIST, SoloOasis::FlatgrassItems::FOG_END_DIST)
    start_music!
    debug_puts "[ROOM] MOUNTED R21 flatgrass"
  end

  def on_exit : Nil
    debug_puts "[ROOM] UNLOADED R21 flatgrass"
    nil
  end
end

Citrine.export_overlay(RoomScene, SoloOasis::GameState)
