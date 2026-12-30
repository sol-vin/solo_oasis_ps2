# AUTO-GENERATED COV1 ROOM OVERLAY: [R05] sad_cactus
# Single-room residency: unloaded completely from PS2 RAM, GS VRAM, & SPU2 RAM on transition.

require "citrine"
require "citrine/overlay"
require "../shared/constants"
require "../shared/palette"
require "../shared/room_registry"
require "../shared/ipc"
require "../shared/room_base"
require "../logic/r05_sad_cactus_logic"

class RoomScene < SoloOasis::RoomBase
  @logic : SoloOasis::SadCactusLogic?

  def initialize(state : SoloOasis::GameState)
    super(
      state,
      SoloOasis::Rooms::SAD_CACTUS,
      "r05_sad_cactus",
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
    load_room_font!(true)
    @clear_color = SoloOasis::Palette::SAD_CACTUS_MINT_SKY
    add_sprite("sp00.cbt", -0.63935_f32, -2.63906_f32, 0.0_f32, 4.2_f32, 6.0_f32, SoloOasis::Config::BILLBOARD_MODE_Y_LOCKED, 0.0_f32, 0.0_f32, 0.0_f32, SoloOasis::Config::MAX_ALPHA_U8_I32)
    @logic = SoloOasis::SadCactusLogic.new(self, Vector3.new(8.125_f32, -2.0_f32, 0.0_f32), -1.5708_f32)
    start_music!
    debug_puts "[ROOM] MOUNTED R05 sad_cactus"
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
    debug_puts "[ROOM] UNLOADED R05 sad_cactus"
    nil
  end
end

Citrine.export_overlay(RoomScene, SoloOasis::GameState)
