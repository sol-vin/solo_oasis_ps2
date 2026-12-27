# AUTO-GENERATED COV1 ROOM OVERLAY: [R01] unknown_caller
# Single-room residency: unloaded completely from PS2 RAM & GS VRAM on transition.

require "citrine"
require "../shared/ipc"
require "../shared/room_base"
require "../gameplay/hub_and_beef"

module RoomOverlayHost
  @@base : SoloOasis::RoomBase? = nil
  @@logic : SoloOasis::UnknownCallerLogic? = nil

  def self.init(ipc_addr : UInt32) : Int32
    spawn = Vector3.new(3.25_f32, -2.0_f32, 0.0_f32)
    b = SoloOasis::RoomBase.new(
      1,
      "r01_unknown_caller",
      ipc_addr,
      spawn,
      -1.5708_f32,
      -1,
      true,
      "music.cas",
      true
    )
    b.add_sprite("sp00.cbt", 0.0_f32, -3.80435_f32, 0.0_f32, 1.02_f32, 2.82_f32, 2, 0.0_f32, 0.0_f32, 0.0_f32, 255)
    lg = SoloOasis::UnknownCallerLogic.new(b)
    lg.set_call_duration(0, 16.53555_f32)
    lg.set_call_duration(1, 13.00722_f32)
    lg.set_call_duration(2, 38.53161_f32)
    lg.set_call_duration(3, 40.70182_f32)
    lg.set_call_duration(4, 40.70182_f32)
    lg.set_call_duration(5, 29.41676_f32)
    lg.set_call_duration(6, 33.16911_f32)
    lg.set_call_duration(7, 16.53555_f32)
    lg.set_call_duration(8, 16.53555_f32)
    lg.set_call_duration(9, 31.20892_f32)
    lg.set_call_duration(10, 5.09648_f32)
    lg.set_call_duration(11, 5.09648_f32)
    lg.set_call_duration(12, 47.54846_f32)
    lg.set_call_duration(13, 17.68366_f32)
    lg.set_call_duration(14, 70.3566_f32)
    lg.set_call_duration(15, 18.78976_f32)
    lg.set_call_duration(16, 2.95428_f32)
    lg.set_call_duration(17, 37.97156_f32)
    lg.set_call_duration(18, 13.42726_f32)
    lg.set_call_duration(19, 5.71254_f32)
    lg.set_call_duration(20, 9.74491_f32)
    lg.set_call_duration(21, 4.63443_f32)
    lg.set_call_duration(22, 8.23277_f32)
    lg.set_key_rect(0, 0.05038_f32, 0.02153_f32, 0.54408_f32, 0.20157_f32)
    lg.set_key_rect(1, 0.38035_f32, 0.01957_f32, 0.25693_f32, 0.20548_f32)
    lg.set_key_rect(2, 0.70781_f32, 0.01957_f32, 0.25945_f32, 0.20352_f32)
    lg.set_key_rect(3, 0.05542_f32, 0.27984_f32, 0.25693_f32, 0.19961_f32)
    lg.set_key_rect(4, 0.38539_f32, 0.27984_f32, 0.25189_f32, 0.19765_f32)
    lg.set_key_rect(5, 0.70781_f32, 0.27593_f32, 0.25693_f32, 0.19765_f32)
    lg.set_key_rect(6, 0.06045_f32, 0.53425_f32, 0.25441_f32, 0.19374_f32)
    lg.set_key_rect(7, 0.38539_f32, 0.53033_f32, 0.24937_f32, 0.19961_f32)
    lg.set_key_rect(8, 0.71033_f32, 0.53229_f32, 0.25189_f32, 0.19569_f32)
    lg.set_key_rect(9, 0.07305_f32, 0.64775_f32, 0.88917_f32, 0.3229_f32)
    lg.set_key_rect(10, 0.39043_f32, 0.78278_f32, 0.24685_f32, 0.19178_f32)
    lg.set_key_rect(11, 0.71033_f32, 0.78278_f32, 0.24433_f32, 0.18591_f32)
    lg.set_key_rect(12, 0.94207_f32, 0.00391_f32, 0.04534_f32, 0.03523_f32)
    @@logic = lg
    b.start_music!
    @@base = b
    debug_puts "[ROOM] MOUNTED R01 unknown_caller"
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
      b.draw_2d_overlays_and_hud(false)
      if lg = @@logic
        lg.draw_2d
      end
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
    debug_puts "[ROOM] UNLOADED R01 unknown_caller"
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
