# AUTO-GENERATED COV1 ROOM OVERLAY: [R18] bathroom
# Single-room residency: unloaded completely from PS2 RAM, GS VRAM, & SPU2 RAM on transition.

require "citrine"
require "citrine/overlay"
require "../shared/constants"
require "../shared/palette"
require "../shared/room_registry"
require "../shared/ipc"
require "../shared/room_base"
require "../logic/r18_bathroom_logic"

class RoomScene < SoloOasis::RoomBase
  @logic : SoloOasis::BathroomLogic?

  def initialize(state : SoloOasis::GameState)
    super(
      state,
      SoloOasis::Rooms::BATHROOM,
      "r18_bathroom",
      Vector3.new(4.875_f32, 0.22433_f32, 0.0_f32),
      -1.5708_f32,
      SoloOasis::Rooms::NONE,
      true,
      "music.cas",
      true
    )
    @logic = nil
  end

  def enter
    add_sprite("sp00.cbt", 0.04345_f32, -0.85092_f32, 0.04041_f32, 1.22_f32, 2.43_f32, SoloOasis::Config::BILLBOARD_MODE_Y_LOCKED, 0.0_f32, 0.0_f32, 0.0_f32, SoloOasis::Config::MAX_ALPHA_U8_I32)
    add_sprite("sp01.cbt", 0.28378_f32, -1.77892_f32, 0.98655_f32, 0.32_f32, 0.405_f32, SoloOasis::Config::BILLBOARD_MODE_Y_LOCKED, 0.0_f32, 0.0_f32, 0.0_f32, SoloOasis::Config::MAX_ALPHA_U8_I32)
    add_sprite("sp01.cbt", 0.2459_f32, -1.77367_f32, 0.68313_f32, 0.32_f32, 0.405_f32, SoloOasis::Config::BILLBOARD_MODE_Y_LOCKED, 0.0_f32, 0.0_f32, 0.0_f32, SoloOasis::Config::MAX_ALPHA_U8_I32)
    add_sprite("sp01.cbt", -0.08289_f32, -1.77367_f32, 0.80973_f32, 0.32_f32, 0.405_f32, SoloOasis::Config::BILLBOARD_MODE_Y_LOCKED, 0.0_f32, 0.0_f32, 0.0_f32, SoloOasis::Config::MAX_ALPHA_U8_I32)
    @logic = SoloOasis::BathroomLogic.new(self, 15)
    start_music!
    debug_puts "[ROOM] MOUNTED R18 bathroom"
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
    debug_puts "[ROOM] UNLOADED R18 bathroom"
    nil
  end
end

Citrine.export_overlay(RoomScene, SoloOasis::GameState)
