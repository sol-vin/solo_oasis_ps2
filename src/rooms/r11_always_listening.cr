# AUTO-GENERATED COV1 ROOM OVERLAY: [R11] always_listening
# Single-room residency: unloaded completely from PS2 RAM, GS VRAM, & SPU2 RAM on transition.

require "citrine"
require "citrine/overlay"
require "../shared/ipc"
require "../shared/room_base"
require "../gameplay/chicken_track"

class RoomScene < SoloOasis::RoomBase
  @logic : SoloOasis::AlwaysListeningLogic?

  def initialize(state : SoloOasis::GameState)
    super(
      state,
      11,
      "r11_always_listening",
      Vector3.new(13.0_f32, -2.0_f32, 0.0_f32),
      -1.5708_f32,
      -1,
      true,
      "music.cas",
      true
    )
    @logic = nil
  end

  def enter
    @clear_color = Color::Black
    enable_fog!(Color::Black, 2.0_f32, 16.0_f32)
    add_sprite("sp00.cbt", 0.0_f32, -3.94575_f32, 0.0_f32, 5.0_f32, 3.57_f32, 2, 0.0_f32, 0.0_f32, 0.0_f32, 255)
    add_zone(10, "ov0.cbt", "", "", "", "", 0.5_f32, 169, 148, 118, 118, 180, 110, 280, 220, 120, 180, 400, 100, 16, 1, false)
    @logic = SoloOasis::AlwaysListeningLogic.new(self)
    start_music!
    debug_puts "[ROOM] MOUNTED R11 always_listening"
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
    debug_puts "[ROOM] UNLOADED R11 always_listening"
    nil
  end
end

Citrine.export_overlay(RoomScene, SoloOasis::GameState)
