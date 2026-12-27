# AUTO-GENERATED COV1 ROOM OVERLAY: [R18] bathroom
# Single-room residency: unloaded completely from PS2 RAM & GS VRAM on transition.

require "citrine"
require "../shared/ipc"
require "../shared/room_base"
require "../gameplay/chicken_track"

module RoomOverlayHost
  @@base : SoloOasis::RoomBase? = nil
  @@logic : SoloOasis::HandVoiceRoomLogic? = nil

  def self.init(ipc_addr : UInt32) : Int32
    spawn = Vector3.new(4.875_f32, 0.22433_f32, 0.0_f32)
    b = SoloOasis::RoomBase.new(
      18,
      "r18_bathroom",
      ipc_addr,
      spawn,
      -1.5708_f32,
      -1,
      true,
      "music.cas",
      true
    )
    b.add_sprite("sp00.cbt", 0.04345_f32, -0.85092_f32, 0.04041_f32, 1.22_f32, 2.43_f32, 2, 0.0_f32, 0.0_f32, 0.0_f32, 255)
    b.add_sprite("sp01.cbt", 0.28378_f32, -1.77892_f32, 0.98655_f32, 0.32_f32, 0.405_f32, 2, 0.0_f32, 0.0_f32, 0.0_f32, 255)
    b.add_sprite("sp01.cbt", 0.2459_f32, -1.77367_f32, 0.68313_f32, 0.32_f32, 0.405_f32, 2, 0.0_f32, 0.0_f32, 0.0_f32, 255)
    b.add_sprite("sp01.cbt", -0.08289_f32, -1.77367_f32, 0.80973_f32, 0.32_f32, 0.405_f32, 2, 0.0_f32, 0.0_f32, 0.0_f32, 255)
    lg = SoloOasis::HandVoiceRoomLogic.new(b, 15, 5.0_f32)
    lg.set_vo_duration(0, 2.12463_f32)
    lg.set_vo_duration(1, 2.61224_f32)
    lg.set_vo_duration(2, 1.9737_f32)
    lg.set_vo_duration(3, 1.63701_f32)
    lg.set_vo_duration(4, 2.84444_f32)
    lg.set_vo_duration(5, 2.11302_f32)
    lg.set_vo_duration(6, 1.43964_f32)
    lg.set_vo_duration(7, 3.20435_f32)
    lg.set_vo_duration(8, 4.91102_f32)
    lg.set_vo_duration(9, 5.74104_f32)
    lg.set_vo_duration(10, 6.43628_f32)
    lg.set_vo_duration(11, 3.56934_f32)
    lg.set_vo_duration(12, 3.76844_f32)
    lg.set_vo_duration(13, 2.52544_f32)
    lg.set_vo_duration(14, 5.49152_f32)
    @@logic = lg
    b.start_music!
    @@base = b
    debug_puts "[ROOM] MOUNTED R18 bathroom"
    1
  end

  def self.step : Int32
    if b = @@base
      dt = b.step_common
      if lg = @@logic
        lg.step(dt)
      end
    end
    1
  end

  def self.draw : Int32
    if b = @@base
      Citrine.clear_background(b.clear_color)
      Citrine.begin_mode_3d(b.fps.camera)
      b.draw_3d_world_and_sprites
      Citrine.end_mode_3d
      if lg = @@logic
        lg.draw_2d_extra
      end
      b.draw_2d_overlays_and_hud(false)
    end
    1
  end

  def self.shutdown : Int32
    if lg = @@logic
      lg.free!
    end
    @@logic = nil
    if b = @@base
      b.shutdown!
    end
    @@base = nil
    debug_puts "[ROOM] UNLOADED R18 bathroom"
    1
  end
end

def __ovl_init(ipc_addr : UInt32) : Int32
  RoomOverlayHost.init(ipc_addr)
end

def __ovl_step : Int32
  RoomOverlayHost.step
end

def __ovl_draw : Int32
  RoomOverlayHost.draw
end

def __ovl_shutdown : Int32
  RoomOverlayHost.shutdown
end
