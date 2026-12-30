# R11: `always_listening` — Atmospheric 3D Particle Field

require "citrine"
require "citrine/particles3d"
require "../shared/palette"
require "../shared/room_registry"
require "../shared/room_base"

module SoloOasis
  class AlwaysListeningLogic
    EMITTER_ORIGIN_Y =  7.88_f32
    EMITTER_BOX_XZ   = 11.50_f32
    EMITTER_BOX_Y    =  1.00_f32
    VEL_BASE_Y       = -0.22_f32
    VEL_SPREAD_XZ    =  0.08_f32
    VEL_SPREAD_Y     =  0.06_f32
    GRAVITY_Y        = -0.50_f32
    SPAWN_RATE       = 14.00_f32
    LIFETIME_MIN_SEC =  7.50_f32
    LIFETIME_MAX_SEC = 10.00_f32
    SIZE_START       =  0.22_f32
    SIZE_END         =  0.20_f32
    ASPECT_RATIO     =  3.00_f32
    PREWARM_DUR_SEC  =  8.50_f32
    PREWARM_STEP_SEC =  0.25_f32

    @base : RoomBase
    @part_tex : Texture
    @emitter : Citrine::Particles3D::ParticleEmitter3D

    def initialize(@base : RoomBase)
      @part_tex = Texture.load(@base.asset_path("part.cbt"))
      @emitter = Citrine::Particles3D::ParticleEmitter3D.new(
        capacity: AlwaysListeningItems::PARTICLE_CAPACITY,
        origin: Vector3.new(0.0_f32, EMITTER_ORIGIN_Y, 0.0_f32),
        shape: Citrine::Particles3D::EmissionShape::Box,
        box_extents: Vector3.new(EMITTER_BOX_XZ, EMITTER_BOX_Y, EMITTER_BOX_XZ),
        velocity_base: Vector3.new(0.0_f32, VEL_BASE_Y, 0.0_f32),
        velocity_spread: Vector3.new(VEL_SPREAD_XZ, VEL_SPREAD_Y, VEL_SPREAD_XZ),
        gravity: Vector3.new(0.0_f32, GRAVITY_Y, 0.0_f32),
        spawn_rate: SPAWN_RATE,
        lifetime_min: LIFETIME_MIN_SEC,
        lifetime_max: LIFETIME_MAX_SEC,
        size_start: SIZE_START,
        size_end: SIZE_END,
        aspect_ratio: ASPECT_RATIO,
        color_start: Palette::WHITE,
        color_end: Palette::LISTENING_PARTICLE_END,
        texture: @part_tex,
        additive: false,
        nearest_filter: true
      )
      @emitter.prewarm(PREWARM_DUR_SEC, PREWARM_STEP_SEC)
    end

    def step(dt : Float32) : Nil
      @emitter.step(dt) if dt > 0.0_f32
      nil
    end

    def draw_3d_extra : Nil
      @emitter.draw(@base.fps.camera)
      nil
    end

    def on_exit : Nil
      @emitter.free!
    end
  end
end
