//
//  ViolinViewController.swift
//  Music App
//
//  Created by Nysa Lalye on 9/7/25.
//

import UIKit
import AudioKit
import AudioKitUI
import AVFoundation

class ViolinViewController: UIViewController {

    let engine = AudioEngine()
    let sampler = AppleSampler()
    var recorder: NodeRecorder?
    var player: AudioPlayer?
    var mixer = Mixer()
    
    let stringNotes: [(name: String, midiNote: MIDINoteNumber)] = [
        ("G", 55), // G3
        ("D", 62), // D4
        ("A", 69), // A4
        ("E", 76)  // E5
    ]

    var recording = false

    let recordButton = UIButton(type: .system)
    let playButton = UIButton(type: .system)

    override func viewDidLoad() {
        super.viewDidLoad()

        setupBackgroundGradient()
        DispatchQueue.main.async { [weak self] in
            self?.setupSampler()
            self?.setupAudio()
        }
        setupUI()
    }

    func setupBackgroundGradient() {
        let gradient = CAGradientLayer()
        gradient.frame = view.bounds
        gradient.colors = [
            UIColor.black.cgColor,
            UIColor(red: 0.4, green: 0, blue: 0, alpha: 1).cgColor // dark red
        ]
        gradient.startPoint = CGPoint(x: 0.5, y: 0)
        gradient.endPoint = CGPoint(x: 0.5, y: 1)
        view.layer.insertSublayer(gradient, at: 0)
    }

    func setupSampler() {
        do {
            print("🎻 Loading violin preset from FluidR3_GM.sf2...")
            try sampler.loadSoundFont("FluidR3_GM", preset: 41, bank: 0) // 40 = Violin in General MIDI
            print("✅ Violin sound loaded successfully.")
        } catch {
            print("❌ Error loading soundfont: \(error)")
        }
    }

    func setupAudio() {
        mixer = Mixer(sampler)
        engine.output = mixer

        do {
            try engine.start()
        } catch {
            print("AudioKit did not start: \(error)")
        }

        do {
            recorder = try NodeRecorder(node: mixer)
        } catch {
            print("Failed to initialize recorder: \(error)")
        }
    }

    func setupUI() {
        title = "Violin"

        // Create string lines as buttons
        let stringStack = UIStackView()
        stringStack.axis = .vertical
        stringStack.alignment = .fill
        stringStack.distribution = .equalSpacing
        stringStack.spacing = 20
        stringStack.translatesAutoresizingMaskIntoConstraints = false
        
        for (name, midiNote) in stringNotes {
            let stringButton = UIButton(type: .system)
            stringButton.setTitle("\(name) String", for: .normal)
            stringButton.titleLabel?.font = UIFont.systemFont(ofSize: 24, weight: .semibold)
            stringButton.setTitleColor(.white, for: .normal)
            stringButton.backgroundColor = UIColor(white: 1.0, alpha: 0.1)
            stringButton.layer.cornerRadius = 6
            stringButton.tag = Int(midiNote)
            stringButton.addTarget(self, action: #selector(stringTapped(_:)), for: .touchUpInside)
            stringStack.addArrangedSubview(stringButton)
            stringButton.heightAnchor.constraint(equalToConstant: 50).isActive = true
        }

        view.addSubview(stringStack)

        // Record button
        recordButton.setTitle("Start Recording", for: .normal)
        recordButton.titleLabel?.font = UIFont.systemFont(ofSize: 20, weight: .medium)
        recordButton.tintColor = .white
        recordButton.backgroundColor = UIColor(white: 1.0, alpha: 0.2)
        recordButton.layer.cornerRadius = 8
        recordButton.translatesAutoresizingMaskIntoConstraints = false
        recordButton.addTarget(self, action: #selector(toggleRecording), for: .touchUpInside)
        view.addSubview(recordButton)

        // Play button
        playButton.setTitle("Play Recording", for: .normal)
        playButton.titleLabel?.font = UIFont.systemFont(ofSize: 20, weight: .medium)
        playButton.tintColor = .white
        playButton.backgroundColor = UIColor(white: 1.0, alpha: 0.2)
        playButton.layer.cornerRadius = 8
        playButton.translatesAutoresizingMaskIntoConstraints = false
        playButton.addTarget(self, action: #selector(playRecording), for: .touchUpInside)
        playButton.isEnabled = false
        view.addSubview(playButton)

        NSLayoutConstraint.activate([
            stringStack.leadingAnchor.constraint(equalTo: view.leadingAnchor, constant: 40),
            stringStack.trailingAnchor.constraint(equalTo: view.trailingAnchor, constant: -40),
            stringStack.topAnchor.constraint(equalTo: view.safeAreaLayoutGuide.topAnchor, constant: 40),

            recordButton.topAnchor.constraint(equalTo: stringStack.bottomAnchor, constant: 60),
            recordButton.centerXAnchor.constraint(equalTo: view.centerXAnchor),
            recordButton.widthAnchor.constraint(equalToConstant: 180),
            recordButton.heightAnchor.constraint(equalToConstant: 50),

            playButton.topAnchor.constraint(equalTo: recordButton.bottomAnchor, constant: 20),
            playButton.centerXAnchor.constraint(equalTo: view.centerXAnchor),
            playButton.widthAnchor.constraint(equalToConstant: 180),
            playButton.heightAnchor.constraint(equalToConstant: 50)
        ])
    }

    @objc func stringTapped(_ sender: UIButton) {
        let midiNote = MIDINoteNumber(sender.tag)
        sampler.play(noteNumber: midiNote, velocity: 100, channel: 0)

        // Stop note after 1 second to simulate a pluck/bow
        DispatchQueue.main.asyncAfter(deadline: .now() + 1.0) {
            self.sampler.stop(noteNumber: midiNote, channel: 0)
        }
    }

    @objc func toggleRecording() {
        guard let recorder = recorder else { return }

        if !recording {
            do {
                try recorder.reset()
                try recorder.record()
                recording = true
                recordButton.setTitle("Stop Recording", for: .normal)
                playButton.isEnabled = false
            } catch {
                print("Failed to start recording: \(error)")
            }
        } else {
            recorder.stop()
            recording = false
            recordButton.setTitle("Start Recording", for: .normal)
            playButton.isEnabled = true
            promptForFilenameAndSave()
        }
    }

    @objc func playRecording() {
        guard let recorder = recorder, let file = recorder.audioFile else { return }

        do {
            player = AudioPlayer(file: file)
            player?.completionHandler = { [weak self] in
                self?.player = nil
            }
            mixer.addInput(player!)
            player?.play()
        } catch {
            print("Failed to play recording: \(error)")
        }
    }

    func promptForFilenameAndSave() {
        let alert = UIAlertController(title: "Save Recording", message: "Enter a filename to save your recording.", preferredStyle: .alert)
        alert.addTextField { textField in
            textField.placeholder = "Filename"
            // Add editing changed target below (after saveAction is defined)
        }
        // Create the save action first, so we can reference it for enabling/disabling
        let saveAction = UIAlertAction(title: "Save", style: .default) { [weak self] _ in
            guard let filename = alert.textFields?.first?.text, !filename.isEmpty else { return }
            self?.saveRecording(withName: filename)
        }
        saveAction.isEnabled = false
        alert.addAction(saveAction)
        alert.addAction(UIAlertAction(title: "Cancel", style: .cancel, handler: nil))

        // Add target for text field to enable/disable saveAction
        if let textField = alert.textFields?.first {
            textField.addTarget(nil, action: #selector(self.filenameTextFieldDidChange(_:)), for: .editingChanged)
        }

        // Present, then add target (since textFields are nil before presentation)
        present(alert, animated: true) {
            if let textField = alert.textFields?.first {
                textField.addTarget(self, action: #selector(self.filenameTextFieldDidChange(_:)), for: .editingChanged)
            }
            // Set initial state
            if let text = alert.textFields?.first?.text, text.isEmpty {
                saveAction.isEnabled = false
            }
        }
    }

    @objc private func filenameTextFieldDidChange(_ textField: UITextField) {
        // Find the alert controller
        if let alert = self.presentedViewController as? UIAlertController,
           let saveAction = alert.actions.first(where: { $0.title == "Save" }),
           let text = textField.text {
            saveAction.isEnabled = !text.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
        }
    }

    func saveRecording(withName name: String) {
        guard let recorder = recorder, let file = recorder.audioFile else { return }

        let fileName = name.hasSuffix(".caf") ? name : name + ".caf"
        let docsDir = FileManager.default.urls(for: .documentDirectory, in: .userDomainMask).first!
        let newFileURL = docsDir.appendingPathComponent(fileName)

        do {
            if FileManager.default.fileExists(atPath: newFileURL.path) {
                try FileManager.default.removeItem(at: newFileURL)
            }
            try FileManager.default.copyItem(at: file.url, to: newFileURL)
            MusicFileManager.shared.addFile(url: newFileURL)
            print("✅ Saved violin recording to:", newFileURL.lastPathComponent)
        } catch {
            print("❌ Failed to save recording:", error)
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
