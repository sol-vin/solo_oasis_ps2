# AUTO-GENERATED COV1 ROOM OVERLAY: [R16] architect
# Single-room residency: unloaded completely from PS2 RAM, GS VRAM, & SPU2 RAM on transition.

require "citrine"
require "citrine/overlay"
require "../shared/constants"
require "../shared/palette"
require "../shared/room_registry"
require "../shared/ipc"
require "../shared/room_base"
require "../logic/r16_architect_logic"

class RoomScene < SoloOasis::RoomBase
  @logic : SoloOasis::ArchitectLogic?

  def initialize(state : SoloOasis::GameState)
    super(
      state,
      SoloOasis::Rooms::ARCHITECT,
      "r16_architect",
      Vector3.new(3.25_f32, 0.2_f32, 0.0_f32),
      -1.5708_f32,
      SoloOasis::Rooms::NONE,
      true,
      "music.cas",
      true
    )
    @logic = nil
  end

  def enter
    add_sprite("sp00.cbt", 0.0_f32, -1.4964_f32, 0.0_f32, 2.27_f32, 2.57_f32, SoloOasis::Config::BILLBOARD_MODE_Y_LOCKED, 0.0_f32, 0.0_f32, 0.0_f32, SoloOasis::Config::MAX_ALPHA_U8_I32)
    @logic = SoloOasis::ArchitectLogic.new(self, 8)
    start_music!
    debug_puts "[ROOM] MOUNTED R16 architect"
  end

  def update_room(dt : Float32) : Nil
    if lg = @logic
      lg.step(dt)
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
    debug_puts "[ROOM] UNLOADED R16 architect"
    nil
  end
end

Citrine.export_overlay(RoomScene, SoloOasis::GameState)
