# R04: `pineapple` — Mid-Air Frozen Apples on Pine Tree & 20 m/s Rigid-Body Physics Throw

require "citrine"
require "citrine/billboard3d"
require "citrine/collision3d"
require "../shared/constants"
require "../shared/room_registry"
require "../shared/room_base"

module SoloOasis
  class PineappleLogic
    POOL_GRAVITY          =  9.8_f32
    APPLE_COLLIDER_RADIUS = 0.18_f32
    APPLE_RESTITUTION     = 0.28_f32
    APPLE_DAMPING         = 0.84_f32
    APPLE_BILLBOARD_SIZE  = 0.30_f32

    HOLD_ANCHOR_DIST      =  1.10_f32
    THROW_ANCHOR_DIST     =  0.85_f32
    THROW_SPEED_MPS       = 20.00_f32
    THROW_UPWARD_LIFT_MPS =  0.60_f32

    FOCUS_MAX_DIST = 2.50_f32
    FOCUS_MIN_DIST = 0.10_f32
    FOCUS_MIN_DOT  = 0.88_f32

    HELD_APPLE_X = 410
    HELD_APPLE_Y = 262
    HELD_APPLE_W =  86
    HELD_APPLE_H =  92
    HAND_DRAW_X  = 399
    HAND_DRAW_Y  = 240
    HAND_DRAW_W  = 140
    HAND_DRAW_H  = 208

    @base : RoomBase
    @apple_tex : Texture
    @hand_tex : Texture
    @hand_ap_tex : Texture
    @pool : Citrine::Collision3D::RigidSpherePool
    @focused_slot : Int32

    def initialize(@base : RoomBase)
      @base.auto_hand_icon = false
      @apple_tex = Texture.load(@base.asset_path("apple.cbt"))
      @hand_tex = Texture.load(@base.asset_path("hand.cbt"))
      @hand_ap_tex = Texture.load(@base.asset_path("hand_ap.cbt"))
      @pool = Citrine::Collision3D::RigidSpherePool.new(PineappleItems::APPLE_POOL_CAPACITY)
      @pool.gravity = POOL_GRAVITY
      @focused_slot = -1
    end

    def spawn_apple(x : Float32, y : Float32, z : Float32, uid : Int32) : Nil
      @base.registry.register_dynamic_body(uid, "frozen_pine_apple")
      @pool.spawn(
        @base.world, Vector3.new(x, y, z), Vector3.zero, APPLE_COLLIDER_RADIUS, uid,
        restitution: APPLE_RESTITUTION, damping: APPLE_DAMPING, frozen: true
      )
      nil
    end

    def step(dt : Float32) : Nil
      return if dt <= 0.0_f32
      fps = @base.fps
      @pool.step(@base.world, dt)
      if fps.held_rigid_slot >= 0
        @pool.set_position(fps.held_rigid_slot, fps.hold_anchor_position(HOLD_ANCHOR_DIST))
      end

      @focused_slot = -1
      if fps.held_rigid_slot < 0
        eye = fps.eye_position
        ld = fps.look_direction
        best_d = FOCUS_MAX_DIST
        i = 0
        while i < @pool.capacity
          if @pool.active?(i) && !@pool.held?(i)
            ap = @pool.position(i)
            dx = ap.x - eye.x
            dy = ap.y - eye.y
            dz = ap.z - eye.z
            d = Math.sqrt(dx * dx + dy * dy + dz * dz).to_f32
            if d > FOCUS_MIN_DIST && d < best_d
              dot = (dx * ld.x + dy * ld.y + dz * ld.z) / d
              if dot > FOCUS_MIN_DOT
                best_d = d
                @focused_slot = i
              end
            end
          end
          i += 1
        end
      end

      @base.state.hand_alpha = (@focused_slot >= 0 && fps.held_rigid_slot < 0) ? Config::HAND_ACTIVE_ALPHA : 0

      if @base.interact_pressed?
        if fps.held_rigid_slot >= 0
          ld = fps.look_direction
          @pool.throw_held(
            @base.world,
            fps.held_rigid_slot,
            fps.hold_anchor_position(THROW_ANCHOR_DIST),
            Vector3.new(
              ld.x * THROW_SPEED_MPS,
              ld.y * THROW_SPEED_MPS + THROW_UPWARD_LIFT_MPS,
              ld.z * THROW_SPEED_MPS
            ),
            false
          )
          fps.held_rigid_slot = -1
        elsif @focused_slot >= 0
          @pool.hold(@base.world, @focused_slot)
          fps.held_rigid_slot = @focused_slot
        end
      end
      nil
    end

    def draw_3d_extra : Nil
      return unless @apple_tex.valid?
      cam = @base.fps.camera
      i = 0
      while i < @pool.capacity
        if @pool.active?(i) && !@pool.held?(i)
          Citrine::Billboard3D.draw(
            cam, @apple_tex, @pool.position(i), APPLE_BILLBOARD_SIZE, APPLE_BILLBOARD_SIZE,
            mode: Citrine::Billboard3D::BillboardMode::YLocked
          )
        end
        i += 1
      end
      nil
    end

    def draw_2d_extra : Nil
      if @base.fps.held_rigid_slot >= 0 && @hand_ap_tex.valid?
        @hand_ap_tex.draw(HELD_APPLE_X, HELD_APPLE_Y, width: HELD_APPLE_W, height: HELD_APPLE_H)
      end
      @hand_tex.draw(HAND_DRAW_X, HAND_DRAW_Y, width: HAND_DRAW_W, height: HAND_DRAW_H) if @hand_tex.valid?
      nil
    end

    def on_exit : Nil
      @pool.free!
    end
  end
end
