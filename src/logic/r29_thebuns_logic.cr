# R29: `thebuns` — 4.0s Looping Curve3D Path Driving `Mookie` Bunny

require "citrine"
require "citrine/billboard3d"
require "../shared/room_base"
require "../shared/sequence_player"

module SoloOasis
  class TheBunsLogic
    DEFAULT_MOOKIE_W =  2.04_f32
    DEFAULT_MOOKIE_H =  2.21_f32
    HOP_FREQ_RAD     = 12.00_f32
    HOP_AMP_Y        =  0.14_f32

    @base : RoomBase
    @mookie_tex : Texture
    @seq : SequencePlayer
    @mookie_track : Int32
    @mw : Float32
    @mh : Float32

    def initialize(@base : RoomBase, @mw : Float32 = DEFAULT_MOOKIE_W, @mh : Float32 = DEFAULT_MOOKIE_H)
      @mookie_tex = Texture.load(@base.asset_path("mookie.cbt"))
      @seq = SequencePlayer.load(@base.asset_path("curve.cseq"))
      @mookie_track = @seq.find_track("mookie:pos")
    end

    def step(dt : Float32) : Nil
    end

    def draw_3d_extra : Nil
      if @mookie_tex.valid? && @seq.loaded && @mookie_track >= 0
        mp = @seq.sample_vec3(@mookie_track, @base.room_time)
        hop = Math.sin(@base.room_time * HOP_FREQ_RAD).abs.to_f32 * HOP_AMP_Y
        Citrine::Billboard3D.draw(
          @base.fps.camera, @mookie_tex,
          Vector3.new(mp.x, mp.y + hop, mp.z),
          @mw, @mh,
          mode: Citrine::Billboard3D::BillboardMode::YLocked
        )
      end
      nil
    end

    def on_exit : Nil
    end
  end
end
