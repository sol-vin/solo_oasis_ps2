# AUTO-GENERATED COV1 ROOM OVERLAY: [R10] a_sunday_drive
# Single-room residency: unloaded completely from PS2 RAM, GS VRAM, & SPU2 RAM on transition.

require "citrine"
require "citrine/overlay"
require "../shared/constants"
require "../shared/palette"
require "../shared/room_registry"
require "../shared/ipc"
require "../shared/room_base"
require "../logic/r10_a_sunday_drive_logic"

class RoomScene < SoloOasis::RoomBase
  @logic : SoloOasis::SundayDriveLogic?

  def initialize(state : SoloOasis::GameState)
    super(
      state,
      SoloOasis::Rooms::A_SUNDAY_DRIVE,
      "r10_a_sunday_drive",
      Vector3.new(13.0_f32, -1.13_f32, 0.0_f32),
      -1.5708_f32,
      SoloOasis::Rooms::NONE,
      true,
      "music.cas",
      true
    )
    @logic = nil
  end

  def enter
    add_footstep("fs0.vag")
    add_footstep("fs1.vag")
    add_footstep("fs2.vag")
    add_sprite("sp00.cbt", 0.0_f32, -2.43792_f32, 0.0_f32, 1.166_f32, 6.6_f32, SoloOasis::Config::BILLBOARD_MODE_Y_LOCKED, 0.0_f32, 0.0_f32, 0.0_f32, SoloOasis::Config::MAX_ALPHA_U8_I32)
    add_zone(SoloOasis::WorldIds::ZONE_TRIGGER_BASE, "ov0.cbt", "", "", "zs0.vag", "", 0.5_f32, 206, 181, 228, 143, 180, 110, 280, 220, 120, 180, 400, 100, 16, TextAlign::Center, false)
    @logic = SoloOasis::SundayDriveLogic.new(self)
    start_music!
    debug_puts "[ROOM] MOUNTED R10 a_sunday_drive"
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
    debug_puts "[ROOM] UNLOADED R10 a_sunday_drive"
    nil
  end
end

Citrine.export_overlay(RoomScene, SoloOasis::GameState)
