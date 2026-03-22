/*
 * Copyright (c) 2014, Peter Rutenbar <pruten@gmail.com>
 * All rights reserved.
 *
 * Redistribution and use in source and binary forms, with or without
 * modification, are permitted provided that the following conditions are met:
 *
 * 1. Redistributions of source code must retain the above copyright notice, this
 * list of conditions and the following disclaimer.
 * 2. Redistributions in binary form must reproduce the above copyright notice,
 * this list of conditions and the following disclaimer in the documentation
 * and/or other materials provided with the distribution.
 *
 * THIS SOFTWARE IS PROVIDED BY THE COPYRIGHT HOLDERS AND CONTRIBUTORS "AS IS" AND
 * ANY EXPRESS OR IMPLIED WARRANTIES, INCLUDING, BUT NOT LIMITED TO, THE IMPLIED
 * WARRANTIES OF MERCHANTABILITY AND FITNESS FOR A PARTICULAR PURPOSE ARE
 * DISCLAIMED. IN NO EVENT SHALL THE COPYRIGHT OWNER OR CONTRIBUTORS BE LIABLE FOR
 * ANY DIRECT, INDIRECT, INCIDENTAL, SPECIAL, EXEMPLARY, OR CONSEQUENTIAL DAMAGES
 * (INCLUDING, BUT NOT LIMITED TO, PROCUREMENT OF SUBSTITUTE GOODS OR SERVICES;
 *  LOSS OF USE, DATA, OR PROFITS; OR BUSINESS INTERRUPTION) HOWEVER CAUSED AND
 * ON ANY THEORY OF LIABILITY, WHETHER IN CONTRACT, STRICT LIABILITY, OR TORT
 * (INCLUDING NEGLIGENCE OR OTHERWISE) ARISING IN ANY WAY OUT OF THE USE OF THIS
 * SOFTWARE, EVEN IF ADVISED OF THE POSSIBILITY OF SUCH DAMAGE.
 */

/*
 * Props to MESS for their EASC register map: http://www.mess.org/mess/driver_info/easc
 * EASC's PCM mode is backwards compatible with ASC, so their registers are very similar.
 */

#include <assert.h>
#include <string.h>
#include <pthread.h>
#include "../core/shoebill.h"

#ifdef __APPLE__
#include <AudioToolbox/AudioToolbox.h>
#endif

#define r_ptr (0x400 + (asc->right_ptr & 0x3ff))
#define l_ptr (asc->left_ptr & 0x3ff)
#define m_ptr (asc->left_ptr & 0x7ff)

#define r_play (0x400 + (asc->right_play_ptr & 0x3ff))
#define l_play (asc->left_play_ptr & 0x3ff)
#define m_play (asc->left_play_ptr & 0x7ff)

#ifdef __APPLE__
static uint32_t asc_sample_rate(apple_sound_chip_registers_t *asc)
{
    switch (asc->clock_ctrl) {
        case 0: return 11127;
        case 2: return 11025;
        case 3: return 22050;
        default: return 22050;
    }
}

static uint16_t asc_fifo_available(apple_sound_chip_registers_t *asc, _Bool is_right)
{
    uint16_t write_p = is_right ? asc->right_ptr : asc->left_ptr;
    uint16_t play_p = is_right ? asc->right_play_ptr : asc->left_play_ptr;
    return (write_p - play_p) & 0x3ff;
}

static void asc_audio_callback(void *inUserData, AudioQueueRef inAQ, AudioQueueBufferRef inBuffer)
{
    apple_sound_chip_registers_t *asc = (apple_sound_chip_registers_t *)inUserData;
    uint8_t *out = (uint8_t *)inBuffer->mAudioData;
    uint32_t frames = inBuffer->mAudioDataByteSize / 2;
    
    pthread_mutex_lock(&asc->audio_lock);
    
    if (asc->asc_mode != 1) {
        memset(out, 0x80, inBuffer->mAudioDataByteSize);
        pthread_mutex_unlock(&asc->audio_lock);
        AudioQueueEnqueueBuffer(inAQ, inBuffer, 0, NULL);
        return;
    }
    
    _Bool stereo = (asc->channel_ctrl & 2) != 0;
    
    for (uint32_t i = 0; i < frames; i++) {
        uint8_t left_sample = 0x80, right_sample = 0x80;
        
        if (stereo) {
            if (asc_fifo_available(asc, 0) > 0) {
                left_sample = asc->buf[l_play];
                asc->left_play_ptr++;
            }
            if (asc_fifo_available(asc, 1) > 0) {
                right_sample = asc->buf[r_play];
                asc->right_play_ptr++;
            }
        } else {
            if (asc_fifo_available(asc, 0) > 0) {
                left_sample = asc->buf[m_play];
                asc->left_play_ptr++;
            }
            right_sample = left_sample;
        }
        
        out[i * 2] = left_sample;
        out[i * 2 + 1] = right_sample;
    }
    
    pthread_mutex_unlock(&asc->audio_lock);
    AudioQueueEnqueueBuffer(inAQ, inBuffer, 0, NULL);
}
#endif

void init_asc_state(void)
{
    memset(&shoe.asc, 0, sizeof(shoe.asc));
    shoe.asc.version = 0x00;
    pthread_mutex_init(&shoe.asc.audio_lock, NULL);
}

void asc_start_audio(void)
{
#ifdef __APPLE__
    apple_sound_chip_registers_t *asc = &shoe.asc;
    
    if (asc->audio_running)
        return;
    
    AudioStreamBasicDescription fmt = {0};
    fmt.mSampleRate = asc_sample_rate(asc);
    fmt.mFormatID = kAudioFormatLinearPCM;
    fmt.mFormatFlags = 0;
    fmt.mBitsPerChannel = 8;
    fmt.mChannelsPerFrame = 2;
    fmt.mBytesPerFrame = 2;
    fmt.mFramesPerPacket = 1;
    fmt.mBytesPerPacket = 2;
    
    AudioQueueRef queue = NULL;
    OSStatus status = AudioQueueNewOutput(&fmt, asc_audio_callback, asc,
                                          NULL, NULL, 0, &queue);
    if (status != 0) {
        slog("asc: AudioQueueNewOutput failed: %d\n", (int)status);
        return;
    }
    asc->audio_queue = queue;
    
    uint32_t buf_size = (uint32_t)(fmt.mSampleRate / 60.0) * fmt.mBytesPerFrame;
    for (int i = 0; i < 3; i++) {
        AudioQueueBufferRef buf = NULL;
        AudioQueueAllocateBuffer(queue, buf_size, &buf);
        buf->mAudioDataByteSize = buf_size;
        memset(buf->mAudioData, 0x80, buf_size);
        asc->audio_buffers[i] = buf;
        AudioQueueEnqueueBuffer(queue, buf, 0, NULL);
    }
    
    AudioQueueSetParameter(queue, kAudioQueueParam_Volume, 1.0);
    AudioQueueStart(queue, NULL);
    asc->audio_running = 1;
    slog("asc: audio started at %u Hz\n", (uint32_t)fmt.mSampleRate);
#endif
}

void asc_stop_audio(void)
{
#ifdef __APPLE__
    apple_sound_chip_registers_t *asc = &shoe.asc;
    
    if (!asc->audio_running)
        return;
    
    AudioQueueRef queue = (AudioQueueRef)asc->audio_queue;
    if (queue) {
        AudioQueueStop(queue, true);
        AudioQueueDispose(queue, true);
    }
    asc->audio_queue = NULL;
    asc->audio_running = 0;
    slog("asc: audio stopped\n");
#endif
}

static uint8_t sound_dma_read_byte(uint16_t addr)
{
    apple_sound_chip_registers_t *asc = &shoe.asc;
    
    if (addr < 0x800) {
        if (asc->asc_mode == 1) {
            // PCM mode (FIFO is append-only)
            if (asc->channel_ctrl & 2) {
                // stereo mode - return the byte referenced by the right pointer
                return asc->buf[r_ptr];
            }
            else {
                // mono mode - return the byte referenced by the left pointer
                return asc->buf[m_ptr];
            }
        }
        else {
            // Off or wavetable mode (FIFO is random access)
            return asc->buf[addr];
        }
    }
    
    switch (addr) {
        case 0x800: // Version
            return asc->version;
            
        case 0x801: // ASC-mode
            return asc->asc_mode;
            
        case 0x802: // Channel control
            return asc->channel_ctrl;
            
        case 0x803: // FIFO control
            return asc->fifo_ctrl;
        
        case 0x804: // FIFO interrupt
            //return asc->fifo_intr;
            return 0xff;
            
        case 0x805: // Unknown (??)
            return asc->unknown1;
            
        case 0x806: // Volume control
            return asc->volume_ctrl;
        
        case 0x807: // Clock control
            return asc->clock_ctrl;
    }
    
    return 0;
}

static void sound_dma_write_byte(uint16_t addr, uint8_t data)
{
    apple_sound_chip_registers_t *asc = &shoe.asc;
    
    if (addr < 0x800) {
        if (asc->asc_mode == 1) {
            pthread_mutex_lock(&asc->audio_lock);
            if (asc->channel_ctrl & 2) {
                if (addr < 0x400) {
                    asc->buf[l_ptr] = data;
                    asc->left_ptr++;
                }
                else {
                    asc->buf[r_ptr] = data;
                    asc->right_ptr++;
                }
            }
            else {
                asc->buf[m_ptr] = data;
                asc->left_ptr++;
            }
            pthread_mutex_unlock(&asc->audio_lock);
            return;
        }
        else {
            asc->buf[addr] = data;
            return;
        }
    }
    else {
        switch (addr) {
            case 0x800:
                break;
                
            case 0x801: {
                uint8_t old_mode = asc->asc_mode;
                asc->asc_mode = data & 0x03;
                if (asc->asc_mode == 1 && old_mode != 1)
                    asc_start_audio();
                else if (asc->asc_mode != 1 && old_mode == 1)
                    asc_stop_audio();
                break;
            }
                
            case 0x802: // Channel control
                // ASC version 0x00 preserves the high bit and low 2 bits
                asc->channel_ctrl = data & 0x83;
                break;
                
            case 0x803:
                asc->fifo_ctrl = data & 0x83;
                if (data & 0x80) {
                    pthread_mutex_lock(&asc->audio_lock);
                    asc->left_ptr = asc->right_ptr = 0;
                    asc->left_play_ptr = asc->right_play_ptr = 0;
                    pthread_mutex_unlock(&asc->audio_lock);
                }
                break;
                
            case 0x804: // FIFO interrupt
                // FIFO interrupt is read-only
                break;
                
            case 0x805: // unknown (???)
                // ASC version 0x00 preserves the high bit and low 4 bits
                // (But what does it do?)
                asc->unknown1 = data & 0x8f;
                break;
                
            case 0x806: // Volume control
                // ASC version 0x00 preserves the high 6 bits
                asc->volume_ctrl = data & 0xfc;
                break;
                
            case 0x807: // Clock control
                // ASC version 0x00 preserves the low 2 bits
                asc->clock_ctrl = data & 0x03;
                break;
        
        }
    }
        
}


void sound_dma_write_raw(uint16_t addr, uint8_t sz, uint32_t data)
{
    int32_t i;
    slog("sound_dma_write: addr=0x%04x sz=%u dat=0x%x\n", addr, sz, data);
    
    for (i = (sz-1) * 8; i >= 0; i -= 8)
        sound_dma_write_byte(addr, (data >> i) & 0xff);
}

uint32_t sound_dma_read_raw(uint16_t addr, uint8_t sz)
{
    uint32_t i, result = 0;
    slog("sound_dma_read: addr=0x%04x sz=%u\n", addr, sz);
    
    for (i=0; i<sz; i++) {
        result <<= 8;
        result |= sound_dma_read_byte(addr + i);
    }
    
    return result;
}




/*
ASC notes:

 buf_a (0x000-0x3ff) -> left
 buf_b (0x400-0x7ff) -> right
 writing to any address in buf_a or buf_b appends to the end pointer in the ring buffer (ignoring the address)
 reading from any address returns... the currently-being-read byte? Or the about-to-be-overwritten byte?
 (def one or the other)
 - Update: MODE=0: You can do regular random read/write access to buf_a/b when MODE=0.
           MODE=1: Writing anywhere within the buffer automatically appends to the end of the ring buffer
                   For stereo mode, writing between 0-0x3ff appends to buf_a, 0x400-0x7ff to buf_b
                   Reading anywhere in the buffer is strange - it seems non-deterministic.
                   Update 2: no wait, it's returning the byte at buf_b's ring pointer, does it always do that?
                   Update 3: yes, it looks like reading anywhere returns the byte at buf_b's pointer in stereo mode,
                             and buf_a's pointer in mono mode
           MODE=2: Same as MODE=0 (?)
 
 - ASC maintains two distinct ring buffer pointers for stereo mode
 
 
 
 
 0x800 - Version (?) MacII only ever seems to TST.B it
 (READ ONLY)
 
 $00 -> My Mac II's ASC's version
 
 $?? -> Mac II's ROM is aware of other non-$00 ASC masks
 
 $b0 -> EASC
 
 ————
 
 0x801 - Mode (?) 0 == no output, 1 == PCM, 2 == wavetable, 3 == hissing static(??)
 - Preserves low 2 bits, ignores high 6 bits
 
 0x802 - Channel selector
 Preserves mask 0x83 (high bit, low 2 bits)
 - High bit is set if “engine overflow” (according to MESS)
 - Low bits, 0x?2 -> stereo output (buf_a -> left, buf_b -> right)
 0x?0 -> Mono output (from buf_a)
 - Switching to stereo from mono produces a blip of sound in the right ear, unless the fifo has been cleared (buf_b), (or unless there was nothing in buf_b to start with)
 
 0x803 - Fifo control (cycle 0x80 to reset the internal FIFO pointer (pointers?))
 Preserves mask 0x83 (high bit, low 2 bits)
 
 0x804 - Fifo interrupt status
 (READ ONLY, doesn’t preserve any written bits (doesn’t acknowledge writes at all?))
 
 0x805 - ???
 - Preserves bits at 0x8F, (high bit, low 4 bits), doesn't seem to do anything
 
 0x806 - Volume control (high 3 bits)
 Preserves top 6 bits, ignores bottom 2 bits. (Only top 3 bits control volume)
 
 0x807 - Clock rate select (0, 2, or 3, I think)
 0x00 -> 11127hz
 0x01 -> Illegal???
 0x02 -> 11025hz
 0x03 -> 22050hz
 Writes to fifo_a/b(?) seem to block for clock rates 0, 2, and 3, but not 1. The speaker clicks like the sound chip is turning off when you set clock to 0x01.
 
 
 
 ASC has more registers past 0x807 for wave table control
 
 
 
 
 
 */
 
 
