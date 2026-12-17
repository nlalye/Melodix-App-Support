//
//  FluteViewController.swift
//  Music App
//
//  Created by Nysa Lalye on 9/7/25.
//

import UIKit
import AVFoundation
import AudioKit
import AudioKitEX
import SoundpipeAudioKit

class FluteViewController: UIViewController {
    // MARK: - Flute Notes
    let notes = ["C", "D", "E", "F", "G", "A", "B"]
    let midiNotes: [UInt8] = [60, 62, 64, 65, 67, 69, 71] // MIDI notes for C4, D4, E4, F4, G4, A4, B4

    var engine = AudioEngine()
    var mixer = Mixer()
    var sampler = AppleSampler()

    var recorder: NodeRecorder?
    var recordedFileURL: URL?
    var isRecording = false
    var isPlayingRecording = false
    var playRecordingPlayer: AVAudioPlayer?

    // UI
    let recordButton = UIButton(type: .system)
    let playRecordingButton = UIButton(type: .system)

    override func viewDidLoad() {
        super.viewDidLoad()
        title = "Flute"
        DispatchQueue.main.async { [weak self] in
            self?.setupAudioKit()
        }
        setupGradientBackground()
        setupNoteButtons()
        setupRecordButtons()
    }

    func setupAudioKit() {
        do {
            try sampler.loadSoundFont("FluidR3_GM", preset: 73, bank: 0)
        } catch {
            print("Failed to load sound font: \(error)")
        }
        mixer.addInput(sampler)
        engine.output = mixer
        do {
            try engine.start()
        } catch {
            print("AudioKit engine failed to start: \(error)")
        }
        do {
            recorder = try NodeRecorder(node: mixer)
        } catch {
            print("Failed to initialize NodeRecorder: \(error)")
        }
    }

    // MARK: - Gradient
    func setupGradientBackground() {
        let gradient = CAGradientLayer()
        gradient.colors = [UIColor.black.cgColor, UIColor.purple.cgColor]
        gradient.startPoint = CGPoint(x: 0.5, y: 0)
        gradient.endPoint = CGPoint(x: 0.5, y: 1)
        gradient.frame = view.bounds
        gradient.zPosition = -1
        view.layer.insertSublayer(gradient, at: 0)
    }

    // MARK: - Note Buttons
    func setupNoteButtons() {
        let stack = UIStackView()
        stack.axis = .vertical
        stack.alignment = .center
        stack.spacing = 16
        stack.translatesAutoresizingMaskIntoConstraints = false

        for (index, note) in notes.enumerated() {
            let button = UIButton(type: .system)
            button.setTitle(note, for: .normal)
            button.setTitleColor(.white, for: .normal)
            button.titleLabel?.font = UIFont.systemFont(ofSize: 28, weight: .bold)
            button.backgroundColor = UIColor.white.withAlphaComponent(0.1)
            button.layer.cornerRadius = 30
            button.layer.masksToBounds = true
            button.layer.borderWidth = 2
            button.layer.borderColor = UIColor.white.cgColor
            button.translatesAutoresizingMaskIntoConstraints = false
            button.widthAnchor.constraint(equalToConstant: 60).isActive = true
            button.heightAnchor.constraint(equalToConstant: 60).isActive = true
            button.tag = index
            button.addTarget(self, action: #selector(noteButtonTapped(_:)), for: .touchUpInside)
            stack.addArrangedSubview(button)
        }
        view.addSubview(stack)
        NSLayoutConstraint.activate([
            stack.centerXAnchor.constraint(equalTo: view.centerXAnchor),
            stack.centerYAnchor.constraint(equalTo: view.centerYAnchor, constant: -40)
        ])
    }

    @objc func noteButtonTapped(_ sender: UIButton) {
        let midiNote = midiNotes[sender.tag]
        playNoteMidi(midiNote: midiNote)
    }

    func playNoteMidi(midiNote: UInt8) {
        sampler.play(noteNumber: midiNote, velocity: 127, channel: 0)
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.5) {
            self.sampler.stop(noteNumber: midiNote, channel: 0)
        }
    }

    // MARK: - Record/Playback Buttons
    func setupRecordButtons() {
        // Record Button
        recordButton.setTitle("Record", for: .normal)
        recordButton.setTitleColor(.white, for: .normal)
        recordButton.titleLabel?.font = UIFont.systemFont(ofSize: 20, weight: .semibold)
        recordButton.backgroundColor = UIColor.systemRed.withAlphaComponent(0.7)
        recordButton.layer.cornerRadius = 22
        recordButton.layer.masksToBounds = true
        recordButton.translatesAutoresizingMaskIntoConstraints = false
        recordButton.widthAnchor.constraint(equalToConstant: 130).isActive = true
        recordButton.heightAnchor.constraint(equalToConstant: 44).isActive = true
        recordButton.addTarget(self, action: #selector(toggleRecording), for: .touchUpInside)
        view.addSubview(recordButton)

        // Play Recording Button
        playRecordingButton.setTitle("Play Recording", for: .normal)
        playRecordingButton.setTitleColor(.white, for: .normal)
        playRecordingButton.titleLabel?.font = UIFont.systemFont(ofSize: 20, weight: .semibold)
        playRecordingButton.backgroundColor = UIColor.systemBlue.withAlphaComponent(0.7)
        playRecordingButton.layer.cornerRadius = 22
        playRecordingButton.layer.masksToBounds = true
        playRecordingButton.translatesAutoresizingMaskIntoConstraints = false
        playRecordingButton.widthAnchor.constraint(equalToConstant: 180).isActive = true
        playRecordingButton.heightAnchor.constraint(equalToConstant: 44).isActive = true
        playRecordingButton.addTarget(self, action: #selector(playRecording), for: .touchUpInside)
        view.addSubview(playRecordingButton)

        NSLayoutConstraint.activate([
            recordButton.centerXAnchor.constraint(equalTo: view.centerXAnchor),
            recordButton.topAnchor.constraint(equalTo: view.centerYAnchor, constant: 260),
            playRecordingButton.centerXAnchor.constraint(equalTo: view.centerXAnchor),
            playRecordingButton.topAnchor.constraint(equalTo: recordButton.bottomAnchor, constant: 18)
        ])
    }

    @objc func toggleRecording() {
        if isRecording {
            finishRecording(success: true)
        } else {
            startRecording()
        }
    }

    func startRecording() {
        do {
            try recorder?.reset()
            try recorder?.record()
            isRecording = true
            recordButton.setTitle("Stop", for: .normal)
            recordButton.backgroundColor = UIColor.systemGray.withAlphaComponent(0.7)
        } catch {
            print("Could not start recording: \(error)")
            isRecording = false
        }
    }

    func finishRecording(success: Bool) {
        recorder?.stop()
        isRecording = false
        recordButton.setTitle("Record", for: .normal)
        recordButton.backgroundColor = UIColor.systemRed.withAlphaComponent(0.7)

        if success, let file = recorder?.audioFile {
            recordedFileURL = file.url
            promptForFileNameAndSave(url: file.url)
        }
    }

    func promptForFileNameAndSave(url: URL) {
        let alert = UIAlertController(
            title: "Save Recording",
            message: "Enter a name for your flute recording.",
            preferredStyle: .alert
        )
        alert.addTextField { textField in
            textField.placeholder = "Recording name"
            textField.addTarget(self, action: #selector(self.alertTextFieldDidChange(_:)), for: .editingChanged)
        }

        let saveAction = UIAlertAction(title: "Save", style: .default, handler: { [weak self] _ in
            guard let self = self else { return }
            let name = alert.textFields?.first?.text?.trimmingCharacters(in: .whitespacesAndNewlines)
            let validName = (name?.isEmpty == false) ? name! : "Flute_Recording"

            let fileName = validName.hasSuffix(".caf") ? validName : validName + ".caf"
            let docsDir = FileManager.default.urls(for: .documentDirectory, in: .userDomainMask).first!
            let destURL = docsDir.appendingPathComponent(fileName)

            do {
                if FileManager.default.fileExists(atPath: destURL.path) {
                    try FileManager.default.removeItem(at: destURL)
                }
                try FileManager.default.copyItem(at: url, to: destURL)
                MusicFileManager.shared.addFile(url: destURL)
                self.recordedFileURL = destURL
                print("✅ Saved flute recording to:", destURL.lastPathComponent)
            } catch {
                print("❌ Failed to save recording:", error)
            }
        })
        saveAction.isEnabled = false
        alert.addAction(saveAction)

        alert.addAction(UIAlertAction(title: "Cancel", style: .cancel, handler: nil))
        present(alert, animated: true, completion: nil)
    }

    @objc func alertTextFieldDidChange(_ sender: UITextField) {
        if let alertController = presentedViewController as? UIAlertController,
           let text = sender.text,
           let saveAction = alertController.actions.first(where: { $0.title == "Save" }) {
            saveAction.isEnabled = !text.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
        }
    }

    @objc func playRecording() {
        guard let url = recordedFileURL else { return }
        do {
            playRecordingPlayer = try AVAudioPlayer(contentsOf: url)
            playRecordingPlayer?.prepareToPlay()
            playRecordingPlayer?.play()
        } catch {
            print("Couldn't play recording: \(error)")
        }
    }
    deinit {
        do {
            recorder?.stop()
            if engine.avEngine.isRunning {
                engine.stop()
            }
            print("🧹 Cleaned up AudioKit resources")
        } catch {
            print("Error during AudioKit cleanup: \(error)")
        }
    }
}
