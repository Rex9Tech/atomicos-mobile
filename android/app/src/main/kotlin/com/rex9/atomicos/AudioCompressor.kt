package com.rex9.atomicos

import android.media.MediaCodec
import android.media.MediaCodecInfo
import android.media.MediaFormat
import android.media.MediaMuxer
import java.io.File
import java.io.FileInputStream
import java.nio.ByteBuffer
import java.nio.ByteOrder

object AudioCompressor {
    private const val SAMPLE_RATE = 16000
    private const val CHANNELS = 1
    private const val TIMEOUT_US = 10_000L

    fun compressWavToM4a(
        inputPath: String,
        outputPath: String,
        bitRate: Int = 32_000,
    ): String? {
        val inputFile = File(inputPath)
        val outputFile = File(outputPath)
        if (!inputFile.exists() || inputFile.length() <= 44L) return null
        if (outputFile.exists()) outputFile.delete()

        var codec: MediaCodec? = null
        var muxer: MediaMuxer? = null
        var muxerStarted = false

        return try {
            val format = MediaFormat.createAudioFormat(
                MediaFormat.MIMETYPE_AUDIO_AAC,
                SAMPLE_RATE,
                CHANNELS,
            ).apply {
                setInteger(
                    MediaFormat.KEY_AAC_PROFILE,
                    MediaCodecInfo.CodecProfileLevel.AACObjectLC,
                )
                setInteger(MediaFormat.KEY_BIT_RATE, bitRate)
                setInteger(MediaFormat.KEY_MAX_INPUT_SIZE, 16_384)
            }

            codec = MediaCodec.createEncoderByType(MediaFormat.MIMETYPE_AUDIO_AAC)
            codec.configure(format, null, null, MediaCodec.CONFIGURE_FLAG_ENCODE)
            codec.start()

            muxer = MediaMuxer(outputPath, MediaMuxer.OutputFormat.MUXER_OUTPUT_MPEG_4)
            var trackIndex = -1

            val bufferInfo = MediaCodec.BufferInfo()
            var inputDone = false
            var outputDone = false
            var totalSamples = 0L
            val readBuffer = ByteArray(8_192)

            FileInputStream(inputFile).use { stream ->
                val dataOffset = findWavDataOffset(stream)
                if (dataOffset < 0) return null

                while (!outputDone) {
                    if (!inputDone) {
                        val inputIndex = codec.dequeueInputBuffer(TIMEOUT_US)
                        if (inputIndex >= 0) {
                            val inputBuffer = codec.getInputBuffer(inputIndex)
                            val maxRead = minOf(readBuffer.size, inputBuffer?.remaining() ?: 0)
                            val readBytes = if (maxRead > 0) stream.read(readBuffer, 0, maxRead) else -1
                            if (readBytes <= 0) {
                                val ptsUs = (totalSamples * 1_000_000L) / SAMPLE_RATE
                                codec.queueInputBuffer(
                                    inputIndex,
                                    0,
                                    0,
                                    ptsUs,
                                    MediaCodec.BUFFER_FLAG_END_OF_STREAM,
                                )
                                inputDone = true
                            } else {
                                inputBuffer?.clear()
                                inputBuffer?.put(readBuffer, 0, readBytes)
                                val ptsUs = (totalSamples * 1_000_000L) / SAMPLE_RATE
                                totalSamples += readBytes / 2L
                                codec.queueInputBuffer(inputIndex, 0, readBytes, ptsUs, 0)
                            }
                        }
                    }

                    var outputIndex = codec.dequeueOutputBuffer(bufferInfo, TIMEOUT_US)
                    while (outputIndex >= 0 || outputIndex == MediaCodec.INFO_OUTPUT_FORMAT_CHANGED) {
                        if (outputIndex == MediaCodec.INFO_OUTPUT_FORMAT_CHANGED) {
                            if (!muxerStarted) {
                                trackIndex = muxer.addTrack(codec.outputFormat)
                                muxer.start()
                                muxerStarted = true
                            }
                        } else if (outputIndex >= 0) {
                            val encodedData = codec.getOutputBuffer(outputIndex)
                            val isConfig = (bufferInfo.flags and MediaCodec.BUFFER_FLAG_CODEC_CONFIG) != 0
                            if (!isConfig && bufferInfo.size > 0 && muxerStarted && encodedData != null) {
                                encodedData.position(bufferInfo.offset)
                                encodedData.limit(bufferInfo.offset + bufferInfo.size)
                                muxer.writeSampleData(trackIndex, encodedData, bufferInfo)
                            }
                            codec.releaseOutputBuffer(outputIndex, false)
                            if ((bufferInfo.flags and MediaCodec.BUFFER_FLAG_END_OF_STREAM) != 0) {
                                outputDone = true
                                break
                            }
                        }
                        outputIndex = codec.dequeueOutputBuffer(bufferInfo, 0L)
                    }
                }
            }

            if (outputFile.exists() && outputFile.length() > 0L) outputPath else null
        } catch (_: Exception) {
            outputFile.delete()
            null
        } finally {
            try {
                if (muxerStarted) muxer?.stop()
            } catch (_: Exception) {}
            try {
                muxer?.release()
            } catch (_: Exception) {}
            try {
                codec?.stop()
            } catch (_: Exception) {}
            try {
                codec?.release()
            } catch (_: Exception) {}
        }
    }

    private fun findWavDataOffset(stream: FileInputStream): Long {
        val header = ByteArray(44)
        val read = stream.read(header)
        if (read < 44) return -1L
        val riff = String(header, 0, 4, Charsets.US_ASCII)
        val wave = String(header, 8, 4, Charsets.US_ASCII)
        if (riff != "RIFF" || wave != "WAVE") return -1L

        val dataTag = String(header, 36, 4, Charsets.US_ASCII)
        if (dataTag == "data") return 44L

        // Scan subchunks if extra metadata chunks sit before 'data'.
        stream.channel.position(12L)
        val chunkHeader = ByteArray(8)
        while (stream.read(chunkHeader) == 8) {
            val id = String(chunkHeader, 0, 4, Charsets.US_ASCII)
            val size = ByteBuffer.wrap(chunkHeader, 4, 4)
                .order(ByteOrder.LITTLE_ENDIAN)
                .int
                .toLong() and 0xFFFFFFFFL
            if (id == "data") {
                return stream.channel.position()
            }
            stream.channel.position(stream.channel.position() + size)
        }
        return -1L
    }
}
