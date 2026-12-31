# R19: `helicopter` — 50 Depth-Sorted Translucent Sea-of-Clouds Below Vibrating Cockpit

require "citrine"
require "citrine/billboard3d"
require "../shared/constants"
require "../shared/palette"
require "../shared/room_registry"
require "../shared/room_base"

module SoloOasis
  struct CloudProp
    property pos : Vector3
    property scale : Float32
    property bob_amp : Float32
    property period : Float32

    def initialize(@pos : Vector3, @scale : Float32, @bob_amp : Float32, @period : Float32)
    end
  end

  class HelicopterLogic
    RNG_SEED              = 0x4E11C097
    HALF_EXTENT_SCALE     =   0.50_f32
    CLOUD_FIELD_SPAN_XZ   =  48.00_f32
    CLOUD_BASE_Y          = -10.57_f32
    CLOUD_JITTER_Y        =   0.25_f32
    CLOUD_SCALE_BASE      =   1.65_f32
    CLOUD_SCALE_SPAN      =   3.10_f32
    CLOUD_BOB_AMP_BASE    =   0.12_f32
    CLOUD_BOB_AMP_SPAN    =   0.55_f32
    CLOUD_PERIOD_BASE_SEC =   6.00_f32
    CLOUD_PERIOD_SPAN_SEC =   6.00_f32
    CLOUD_PHASE_STEP      =   0.29_f32
    CLOUD_ASPECT_RATIO    =  1.333_f32

    COCKPIT_VIB_FREQ_X = 34.00_f32
    COCKPIT_VIB_FREQ_Y = 29.00_f32
    COCKPIT_VIB_AMP_PX =  1.50_f32
    COCKPIT_SRC_MID    =         2
    COCKPIT_SRC_MAX    =         4

    @base : RoomBase
    @cockpit_tex : Texture
    @cloud_tex : Texture
    @clouds : Array(CloudProp)

    def initialize(@base : RoomBase)
      @base.footsteps_enabled = false
      @cockpit_tex = Texture.load(@base.asset_path("cockpit.cbt"))
      @cloud_tex = Texture.load(@base.asset_path("cloud.cbt"))
      @clouds = Array(CloudProp).new(HelicopterItems::CLOUD_COUNT)

      rng = Random.new(RNG_SEED)
      i = 0
      while i < HelicopterItems::CLOUD_COUNT
        rx = (rng.next_float - HALF_EXTENT_SCALE) * CLOUD_FIELD_SPAN_XZ
        ry = CLOUD_BASE_Y + rng.next_float * CLOUD_JITTER_Y
        rz = (rng.next_float - HALF_EXTENT_SCALE) * CLOUD_FIELD_SPAN_XZ
        sc = CLOUD_SCALE_BASE + rng.next_float * CLOUD_SCALE_SPAN
        b_amp = CLOUD_BOB_AMP_BASE + rng.next_float * CLOUD_BOB_AMP_SPAN
        b_per = CLOUD_PERIOD_BASE_SEC + rng.next_float * CLOUD_PERIOD_SPAN_SEC
        @clouds << CloudProp.new(Vector3.new(rx, ry, rz), sc, b_amp, b_per)
        i += 1
      end
    end

    def step(dt : Float32) : Nil
    end

    def draw_3d_extra : Nil
      return unless @cloud_tex.valid?
      cam = @base.fps.camera
      t = @base.room_time
      Citrine::Billboard3D.clear_queue
      i = 0
      while i < @clouds.size
        c = @clouds[i]
        cyc = (t / c.period) + i.to_f32 * CLOUD_PHASE_STEP
        ci = cyc.to_i32
        fr = cyc - ci.to_f32
        u = (ci & 1) == 0 ? fr : (1.0_f32 - fr)
        bob = c.bob_amp * (u * u * (3.0_f32 - 2.0_f32 * u))
        Citrine::Billboard3D.enqueue_translucent(
          cam, @cloud_tex,
          Vector3.new(c.pos.x, c.pos.y + bob, c.pos.z),
          c.scale * CLOUD_ASPECT_RATIO, c.scale,
          mode: Citrine::Billboard3D::BillboardMode::YLocked,
          tint: Palette::HELICOPTER_CLOUD_TINT,
          nearest_filter: true
        )
        i += 1
      end
      Citrine::Billboard3D.flush_translucent(cam)
      nil
    end

    def draw_2d_extra : Nil
      if @cockpit_tex.valid?
        vib_x = (Math.sin(@base.room_time * COCKPIT_VIB_FREQ_X).to_f32 * COCKPIT_VIB_AMP_PX).to_i32
        vib_y = (Math.cos(@base.room_time * COCKPIT_VIB_FREQ_Y).to_f32 * COCKPIT_VIB_AMP_PX).to_i32
        sx = (COCKPIT_SRC_MID + vib_x).clamp(0, COCKPIT_SRC_MAX)
        sy = (COCKPIT_SRC_MID + vib_y).clamp(0, COCKPIT_SRC_MAX)
        @cockpit_tex.draw(
          0, 0, width: Config::SCREEN_WIDTH, height: Config::SCREEN_HEIGHT,
          src: Rect.new(
            sx.to_f32, sy.to_f32,
            (@cockpit_tex.width - COCKPIT_SRC_MAX).to_f32,
            (@cockpit_tex.height - COCKPIT_SRC_MAX).to_f32
          )
        )
      end
      nil
    end

    def on_exit : Nil
    end
  end
end
