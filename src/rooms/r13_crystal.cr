# AUTO-GENERATED COV1 ROOM OVERLAY: [R13] crystal
# Single-room residency: unloaded completely from PS2 RAM, GS VRAM, & SPU2 RAM on transition.

require "citrine"
require "citrine/overlay"
require "../shared/constants"
require "../shared/palette"
require "../shared/room_registry"
require "../shared/ipc"
require "../shared/room_base"
require "../logic/r13_crystal_logic"

class RoomScene < SoloOasis::RoomBase
  @logic : SoloOasis::CrystalLogic?

  def initialize(state : SoloOasis::GameState)
    super(
      state,
      SoloOasis::Rooms::CRYSTAL,
      "r13_crystal",
      Vector3.new(8.125_f32, -2.0_f32, 0.0_f32),
      -1.5708_f32,
      SoloOasis::Rooms::NONE,
      true,
      "music.cas",
      true
    )
    @logic = nil
  end

  def enter
    add_sprite("sp00.cbt", 0.0_f32, -3.2898_f32, 0.0_f32, 3.2_f32, 3.2_f32, SoloOasis::Config::BILLBOARD_MODE_Y_LOCKED, 0.0_f32, 0.0_f32, 0.0_f32, SoloOasis::Config::MAX_ALPHA_U8_I32)
    @logic = SoloOasis::CrystalLogic.new(self)
    start_music!
    debug_puts "[ROOM] MOUNTED R13 crystal"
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
    debug_puts "[ROOM] UNLOADED R13 crystal"
    nil
  end
end

Citrine.export_overlay(RoomScene, SoloOasis::GameState)
