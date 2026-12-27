# Solo Oasis PS2 Binary Sequence & Keyframe Timeline Runtime (`CSEQ` v1)
# Project-specific runtime reader paired with `tools/timeline_baker.cr`.

require "citrine"
require "citrine/math"

module SoloOasis
  # Zero-allocation binary keyframe sequence evaluator reading 4-byte aligned `.cseq` files
  # directly from atomic Emotion Engine memory. Supports multi-track `Float32`, `Vector3`,
  # `Int32`, `Bool`, and `Color` keyframes synchronized to `Audio.stream_elapsed_seconds`
  # or local room timers.
  class SequencePlayer
    KIND_FLOAT_LINEAR = 0
    KIND_FLOAT_STEP   = 1
    KIND_FLOAT_CUBIC  = 2
    KIND_VEC3_LINEAR  = 3
    KIND_VEC3_STEP    = 4
    KIND_VEC3_CUBIC   = 5
    KIND_INT_STEP     = 6
    KIND_BOOL_STEP    = 7
    KIND_COLOR_LINEAR = 8
    KIND_COLOR_STEP   = 9

    def self.hash_target(name : String) : UInt32
      h = 0x811C9DC5_u32
      i = 0
      n = name.bytesize
      while i < n
        b = name.byte_at(i).to_u32
        h = (h ^ b) &* 0x01000193_u32
        i += 1
      end
      h
    end

    getter duration : Float32
    getter track_count : Int32
    getter cue_count : Int32
    getter loop_timeline : Bool
    getter loaded : Bool

    @buf : Pointer(UInt8)
    @buf_size : Int32
    @cursors : Pointer(Int32)

    def initialize
      @duration = 0.0_f32
      @track_count = 0
      @cue_count = 0
      @loop_timeline = false
      @loaded = false
      @buf = Pointer(UInt8).null
      @buf_size = 0
      @cursors = Pointer(Int32).null
    end

    def self.load(path : String) : SequencePlayer
      p = SequencePlayer.new
      p.load_from_file(path)
      p
    end

    def load_from_file(path : String) : Bool
      free!
      fsize = Citrine.fs_size(path)
      return false if fsize < 16

      aligned = (fsize + 15) & ~15
      raw = Pointer(UInt8).malloc(aligned)
      got = Citrine.fs_read_chunk(path, 0, raw, fsize)
      if got < 16 || raw[0] != 0x43_u8 || raw[1] != 0x53_u8 || raw[2] != 0x45_u8 || raw[3] != 0x51_u8
        GC.free(raw.as(Void*))
        return false
      end

      u32_ptr = raw.as(Pointer(UInt32))
      f32_ptr = raw.as(Pointer(Float32))

      ver_flags = u32_ptr[1]
      flags = (ver_flags >> 16) & 0xFFFF_u32
      @loop_timeline = (flags & 1_u32) != 0_u32
      @duration = f32_ptr[2]

      counts = u32_ptr[3]
      @track_count = (counts & 0xFFFF_u32).to_i32
      @cue_count = ((counts >> 16) & 0xFFFF_u32).to_i32

      @buf = raw
      @buf_size = fsize
      if @track_count > 0
        @cursors = Pointer(Int32).malloc(@track_count)
        ti = 0
        while ti < @track_count
          @cursors[ti] = 0
          ti += 1
        end
      end
      @loaded = true
      true
    end

    def free! : Nil
      if @loaded
        if @track_count > 0
          GC.free(@cursors.as(Void*))
        end
        GC.free(@buf.as(Void*))
      end
      @buf = Pointer(UInt8).null
      @cursors = Pointer(Int32).null
      @buf_size = 0
      @track_count = 0
      @cue_count = 0
      @loaded = false
      nil
    end

    def find_track_hash(target_hash : UInt32) : Int32
      return -1 unless @loaded
      u32_ptr = @buf.as(Pointer(UInt32))
      i = 0
      while i < @track_count
        th = u32_ptr[4 + (i << 2)]
        return i if th == target_hash
        i += 1
      end
      -1
    end

    def find_track(target_name : String) : Int32
      find_track_hash(SequencePlayer.hash_target(target_name))
    end

    def sample_float(track_idx : Int32, time_sec : Float32, default : Float32 = 0.0_f32) : Float32
      return default if !@loaded || track_idx < 0 || track_idx >= @track_count
      t = clamp_time(time_sec)
      u32_ptr = @buf.as(Pointer(UInt32))
      tbase = 4 + (track_idx << 2)
      meta = u32_ptr[tbase + 1]
      kind = (meta & 0xFF_u32).to_i32
      k_cnt = ((meta >> 16) & 0xFFFF_u32).to_i32
      return default if k_cnt <= 0

      t_off = (u32_ptr[tbase + 2] >> 2).to_i32
      v_off = (u32_ptr[tbase + 3] >> 2).to_i32
      f32_ptr = @buf.as(Pointer(Float32))

      lo, frac = locate_key(track_idx, f32_ptr, t_off, k_cnt, t)
      v0 = f32_ptr[v_off + lo]
      return v0 if kind == KIND_FLOAT_STEP || lo + 1 >= k_cnt
      v1 = f32_ptr[v_off + lo + 1]
      eff_f = kind == KIND_FLOAT_CUBIC ? (frac * frac * (3.0_f32 - 2.0_f32 * frac)) : frac
      v0 + (v1 - v0) * eff_f
    end

    def sample_vec3(track_idx : Int32, time_sec : Float32, default : Vector3 = Vector3.zero) : Vector3
      return default if !@loaded || track_idx < 0 || track_idx >= @track_count
      t = clamp_time(time_sec)
      u32_ptr = @buf.as(Pointer(UInt32))
      tbase = 4 + (track_idx << 2)
      meta = u32_ptr[tbase + 1]
      kind = (meta & 0xFF_u32).to_i32
      k_cnt = ((meta >> 16) & 0xFFFF_u32).to_i32
      return default if k_cnt <= 0

      t_off = (u32_ptr[tbase + 2] >> 2).to_i32
      v_off = (u32_ptr[tbase + 3] >> 2).to_i32
      f32_ptr = @buf.as(Pointer(Float32))

      lo, frac = locate_key(track_idx, f32_ptr, t_off, k_cnt, t)
      b0 = v_off + lo * 3
      x0 = f32_ptr[b0]
      y0 = f32_ptr[b0 + 1]
      z0 = f32_ptr[b0 + 2]
      if kind == KIND_VEC3_STEP || lo + 1 >= k_cnt
        return Vector3.new(x0, y0, z0)
      end

      b1 = b0 + 3
      eff_f = kind == KIND_VEC3_CUBIC ? (frac * frac * (3.0_f32 - 2.0_f32 * frac)) : frac
      Vector3.new(
        x0 + (f32_ptr[b1] - x0) * eff_f,
        y0 + (f32_ptr[b1 + 1] - y0) * eff_f,
        z0 + (f32_ptr[b1 + 2] - z0) * eff_f
      )
    end

    def sample_int(track_idx : Int32, time_sec : Float32, default : Int32 = 0) : Int32
      return default if !@loaded || track_idx < 0 || track_idx >= @track_count
      t = clamp_time(time_sec)
      u32_ptr = @buf.as(Pointer(UInt32))
      tbase = 4 + (track_idx << 2)
      meta = u32_ptr[tbase + 1]
      k_cnt = ((meta >> 16) & 0xFFFF_u32).to_i32
      return default if k_cnt <= 0

      t_off = (u32_ptr[tbase + 2] >> 2).to_i32
      v_off = (u32_ptr[tbase + 3] >> 2).to_i32
      f32_ptr = @buf.as(Pointer(Float32))
      i32_ptr = @buf.as(Pointer(Int32))

      lo, _frac = locate_key(track_idx, f32_ptr, t_off, k_cnt, t)
      i32_ptr[v_off + lo]
    end

    def sample_bool(track_idx : Int32, time_sec : Float32, default : Bool = false) : Bool
      sample_int(track_idx, time_sec, default ? 1 : 0) != 0
    end

    def sample_color(track_idx : Int32, time_sec : Float32, default : Color = Color::White) : Color
      return default if !@loaded || track_idx < 0 || track_idx >= @track_count
      t = clamp_time(time_sec)
      u32_ptr = @buf.as(Pointer(UInt32))
      tbase = 4 + (track_idx << 2)
      meta = u32_ptr[tbase + 1]
      kind = (meta & 0xFF_u32).to_i32
      k_cnt = ((meta >> 16) & 0xFFFF_u32).to_i32
      return default if k_cnt <= 0

      t_off = (u32_ptr[tbase + 2] >> 2).to_i32
      v_off = (u32_ptr[tbase + 3] >> 2).to_i32
      f32_ptr = @buf.as(Pointer(Float32))

      lo, frac = locate_key(track_idx, f32_ptr, t_off, k_cnt, t)
      c0 = u32_ptr[v_off + lo]
      r0 = (c0 & 0xFF_u32).to_f32
      g0 = ((c0 >> 8) & 0xFF_u32).to_f32
      b0 = ((c0 >> 16) & 0xFF_u32).to_f32
      a0 = ((c0 >> 24) & 0xFF_u32).to_f32
      if kind == KIND_COLOR_STEP || lo + 1 >= k_cnt
        return Color.new(r0.to_u8, g0.to_u8, b0.to_u8, a0.to_u8)
      end

      c1 = u32_ptr[v_off + lo + 1]
      r1 = (c1 & 0xFF_u32).to_f32
      g1 = ((c1 >> 8) & 0xFF_u32).to_f32
      b1 = ((c1 >> 16) & 0xFF_u32).to_f32
      a1 = ((c1 >> 24) & 0xFF_u32).to_f32
      Color.new(
        (r0 + (r1 - r0) * frac).clamp(0.0_f32, 255.0_f32).to_u8,
        (g0 + (g1 - g0) * frac).clamp(0.0_f32, 255.0_f32).to_u8,
        (b0 + (b1 - b0) * frac).clamp(0.0_f32, 255.0_f32).to_u8,
        (a0 + (a1 - a0) * frac).clamp(0.0_f32, 255.0_f32).to_u8
      )
    end

    private def clamp_time(t : Float32) : Float32
      return 0.0_f32 if t <= 0.0_f32 || @duration <= 0.0001_f32
      if t >= @duration
        if @loop_timeline
          rem = t
          while rem >= @duration
            rem -= @duration
          end
          return rem
        else
          return @duration
        end
      end
      t
    end

    private def locate_key(
      track_idx : Int32,
      f32_ptr : Pointer(Float32),
      t_off : Int32,
      k_cnt : Int32,
      t : Float32,
    ) : Tuple(Int32, Float32)
      return {0, 0.0_f32} if k_cnt <= 1
      t_first = f32_ptr[t_off]
      return {0, 0.0_f32} if t <= t_first
      last = k_cnt - 1
      t_last = f32_ptr[t_off + last]
      return {last, 0.0_f32} if t >= t_last

      cur = @cursors[track_idx]
      cur = 0 if cur < 0 || cur >= last

      if f32_ptr[t_off + cur] <= t
        steps = 0
        while cur + 1 < last && f32_ptr[t_off + cur + 1] <= t && steps < 4
          cur += 1
          steps += 1
        end
        if f32_ptr[t_off + cur + 1] > t
          @cursors[track_idx] = cur
          t0 = f32_ptr[t_off + cur]
          t1 = f32_ptr[t_off + cur + 1]
          span = t1 - t0
          frac = span > 0.00001_f32 ? ((t - t0) / span) : 0.0_f32
          return {cur, frac}
        end
      end

      lo = 0
      hi = last
      while lo + 1 < hi
        mid = (lo + hi) >> 1
        if f32_ptr[t_off + mid] <= t
          lo = mid
        else
          hi = mid
        end
      end
      @cursors[track_idx] = lo
      t0 = f32_ptr[t_off + lo]
      t1 = f32_ptr[t_off + hi]
      span = t1 - t0
      frac = span > 0.00001_f32 ? ((t - t0) / span) : 0.0_f32
      {lo, frac}
    end
  end
end
