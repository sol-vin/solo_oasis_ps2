# AUTO-GENERATED COV1 ROOM OVERLAY: [R29] thebuns
# Single-room residency: unloaded completely from PS2 RAM, GS VRAM, & SPU2 RAM on transition.

require "citrine"
require "citrine/overlay"
require "../shared/constants"
require "../shared/palette"
require "../shared/room_registry"
require "../shared/ipc"
require "../shared/room_base"
require "../logic/r29_thebuns_logic"

class RoomScene < SoloOasis::RoomBase
  @logic : SoloOasis::TheBunsLogic?

  def initialize(state : SoloOasis::GameState)
    super(
      state,
      SoloOasis::Rooms::THE_BUNS,
      "r29_thebuns",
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
    add_sprite("sp00.cbt", 0.04345_f32, -11.75056_f32, 0.04041_f32, 2.952_f32, 1.818_f32, SoloOasis::Config::BILLBOARD_MODE_Y_LOCKED, 0.0_f32, 0.0_f32, 0.0_f32, SoloOasis::Config::MAX_ALPHA_U8_I32)
    add_sprite("sp01.cbt", 0.07093_f32, -11.43361_f32, -2.36089_f32, 1.52_f32, 2.312_f32, SoloOasis::Config::BILLBOARD_MODE_Y_LOCKED, 0.0_f32, 0.0_f32, 0.0_f32, SoloOasis::Config::MAX_ALPHA_U8_I32)
    @logic = SoloOasis::TheBunsLogic.new(self, 2.04_f32, 2.21_f32)
    start_music!
    debug_puts "[ROOM] MOUNTED R29 thebuns"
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

  def on_exit : Nil
    if lg = @logic
      lg.on_exit
    end
    @logic = nil
    debug_puts "[ROOM] UNLOADED R29 thebuns"
    nil
  end
end

Citrine.export_overlay(RoomScene, SoloOasis::GameState)
