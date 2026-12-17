//
//  AudioKitNotePlayer.swift
//  Music App
//
//  Created by Nysa Lalye on 10/11/25.
//

import Foundation

import AudioKit
import AudioKitEX
import AVFoundation
import SoundpipeAudioKit

class AudioKitNotePlayer {
    private let osc = Oscillator()
    var node: Node { osc }

    init() {
        osc.amplitude = 0.3
    }

    func play(note: MIDINoteNumber) {
        osc.frequency = note.midiNoteToFrequency()
        osc.start()
    }

    func stop() {
        osc.stop()
    }
}
