# R10: `a_sunday_drive` — Car Dashboard HUD & Interactive Dual Horn

require "citrine"
require "citrine/audio"
require "../shared/constants"
require "../shared/room_base"

module SoloOasis
  class SundayDriveLogic
    DRIVE_FOOTSTEP_INTERVAL = 3.00_f32
    DRIVE_FOOTSTEP_VOLUME   = 0.55_f32
    DASH_BOB_FREQ_RAD       = 9.00_f32
    DASH_BOB_AMP_PX         = 1.50_f32
    DASH_SRC_MID_Y          =        2
    DASH_SRC_MAX_Y          =        4

    @base : RoomBase
    @car_tex : Texture
    @horns : Citrine::Audio::SoundGroup

    def initialize(@base : RoomBase)
      @base.fps.footstep_interval = DRIVE_FOOTSTEP_INTERVAL
      @base.footstep_volume = DRIVE_FOOTSTEP_VOLUME
      @car_tex = Texture.load(@base.asset_path("car.cbt"))
      @horns = Citrine::Audio::SoundGroup.load([
        @base.asset_path("horn0.vag"),
        @base.asset_path("horn1.vag"),
      ], Audio::Bus::SFX)
    end

    def step(dt : Float32) : Nil
      return if dt <= 0.0_f32
      if @base.interact_pressed?
        @horns.play_next
      end
      nil
    end

    def draw_2d_extra : Nil
      if @car_tex.valid?
        bob = (Math.sin(@base.room_time * DASH_BOB_FREQ_RAD).to_f32 * DASH_BOB_AMP_PX).to_i32
        sy = (DASH_SRC_MID_Y - bob).clamp(0, DASH_SRC_MAX_Y)
        @car_tex.draw(
          0, 0, width: Config::SCREEN_WIDTH, height: Config::SCREEN_HEIGHT,
          src: Rect.new(0.0_f32, sy.to_f32, @car_tex.width.to_f32, (@car_tex.height - DASH_SRC_MAX_Y).to_f32)
        )
      end
      nil
    end

    def on_exit : Nil
    end
  end
end
