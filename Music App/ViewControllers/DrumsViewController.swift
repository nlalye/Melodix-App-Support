//
//  DrumsViewController.swift
//  Music App
//
//  Created by Nysa Lalye on 8/15/25.
//

import UIKit
import AudioKit
import AVFoundation

class DrumsViewController: UIViewController {

    let engine = AudioEngine()
    let mixer = Mixer()
    let sampler = AppleSampler()
    var recorder: NodeRecorder?
    var recordedFile: AVAudioFile?
    var isRecording = false

    let drumPads: [(midiNote: MIDINoteNumber, color: UIColor, name: String)] = [
        (36, .systemRed, "KICK"),
        (38, .systemBlue, "SNARE"),
        (42, .systemYellow, "HIHAT"),
        (45, .systemGreen, "TOM"),
        (49, .systemOrange, "CRASH"),
        (51, .systemPurple, "RIDE"),
        (47, .systemTeal, "TOM2"),
        (48, .systemPink, "TOM3"),
        (55, .systemIndigo, "SPLASH")
    ]

    override func viewDidLoad() {
        super.viewDidLoad()
        setupGradientBackground()
        title = "Drum Pad"
        setupPadLayout()
        setupRecordingControls()
        DispatchQueue.main.async { [weak self] in
            self?.setupAudioKit()
        }
    }

    func setupGradientBackground() {
        let gradientLayer = CAGradientLayer()
        gradientLayer.frame = view.bounds
        gradientLayer.colors = [
            UIColor.black.cgColor,
            UIColor.darkGray.cgColor
        ]
        gradientLayer.locations = [0, 1]
        gradientLayer.startPoint = CGPoint(x: 0, y: 0)
        gradientLayer.endPoint = CGPoint(x: 1, y: 1)
        view.layer.insertSublayer(gradientLayer, at: 0)
    }

    func setupAudioKit() {
        do {
            if let sf2URL = Bundle.main.url(forResource: "FluidR3_GM", withExtension: "sf2") {
                try sampler.loadSoundFont(sf2URL.path, preset: 0, bank: 128)
            } else {
                print("SoundFont file not found")
            }
        } catch {
            print("Error loading SoundFont: \(error)")
        }

        mixer.addInput(sampler)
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

    // MARK: - Drum Pad UI

    func setupPadLayout() {
        let rows = 3
        let cols = 3
        let horizontalMargin: CGFloat = 16
        let verticalMargin: CGFloat = 16

        let totalHorizontalSpacing = CGFloat(cols + 1) * horizontalMargin
        let totalVerticalSpacing = CGFloat(rows + 1) * verticalMargin

        let padWidth = (view.frame.width - totalHorizontalSpacing) / CGFloat(cols)
        let padHeight = padWidth // square pads

        let totalGridHeight = CGFloat(rows) * padHeight + totalVerticalSpacing
        let startY = (view.frame.height - totalGridHeight - 100) / 2

        for row in 0..<rows {
            for col in 0..<cols {
                let index = row * cols + col
                guard index < drumPads.count else { continue }

                let pad = drumPads[index]
                let button = UIButton(type: .system)
                button.backgroundColor = pad.color.withAlphaComponent(0.7)
                button.layer.cornerRadius = 16
                button.layer.borderColor = UIColor.white.cgColor
                button.layer.borderWidth = 1.5
                button.tag = index
                button.setTitle(pad.name, for: .normal)
                button.setTitleColor(.white, for: .normal)
                button.titleLabel?.font = UIFont.boldSystemFont(ofSize: 16)
                button.addTarget(self, action: #selector(padTapped(_:)), for: .touchUpInside)

                let x = horizontalMargin + CGFloat(col) * (padWidth + horizontalMargin)
                let y = startY + verticalMargin + CGFloat(row) * (padHeight + verticalMargin)
                button.frame = CGRect(x: x, y: y, width: padWidth, height: padHeight)

                view.addSubview(button)
            }
        }
    }

    func setupRecordingControls() {
        let recordButton = UIButton(type: .system)
        recordButton.setTitle("Record", for: .normal)
        recordButton.setTitleColor(.white, for: .normal)
        recordButton.titleLabel?.font = UIFont.systemFont(ofSize: 18, weight: .medium)
        recordButton.backgroundColor = .systemRed
        recordButton.layer.cornerRadius = 10
        recordButton.translatesAutoresizingMaskIntoConstraints = false
        recordButton.addTarget(self, action: #selector(toggleRecording(_:)), for: .touchUpInside)
        view.addSubview(recordButton)

        let playButton = UIButton(type: .system)
        playButton.setTitle("Play Recording", for: .normal)
        playButton.setTitleColor(.white, for: .normal)
        playButton.titleLabel?.font = UIFont.systemFont(ofSize: 18, weight: .medium)
        playButton.backgroundColor = .systemBlue
        playButton.layer.cornerRadius = 10
        playButton.translatesAutoresizingMaskIntoConstraints = false
        playButton.addTarget(self, action: #selector(playRecording), for: .touchUpInside)
        view.addSubview(playButton)

        NSLayoutConstraint.activate([
            recordButton.bottomAnchor.constraint(equalTo: view.safeAreaLayoutGuide.bottomAnchor, constant: -20),
            recordButton.leadingAnchor.constraint(equalTo: view.leadingAnchor, constant: 32),
            recordButton.widthAnchor.constraint(equalToConstant: 100),
            recordButton.heightAnchor.constraint(equalToConstant: 50),

            playButton.bottomAnchor.constraint(equalTo: view.safeAreaLayoutGuide.bottomAnchor, constant: -20),
            playButton.trailingAnchor.constraint(equalTo: view.trailingAnchor, constant: -32),
            playButton.widthAnchor.constraint(equalToConstant: 140),
            playButton.heightAnchor.constraint(equalToConstant: 50)
        ])
    }

    // MARK: - Actions

    @objc func padTapped(_ sender: UIButton) {
        let index = sender.tag
        guard index >= 0 && index < drumPads.count else { return }
        let pad = drumPads[index]
        sampler.play(noteNumber: pad.midiNote, velocity: 127, channel: 10)

        DispatchQueue.main.asyncAfter(deadline: .now() + 0.5) { [weak self] in
            self?.sampler.stop(noteNumber: pad.midiNote, channel: 10)
        }

        let originalColor = sender.backgroundColor
        sender.backgroundColor = .systemOrange.withAlphaComponent(0.7)
        UIView.animate(withDuration: 0.2, animations: {
            sender.transform = CGAffineTransform(scaleX: 0.9, y: 0.9)
        }) { _ in
            UIView.animate(withDuration: 0.2) {
                sender.transform = .identity
                sender.backgroundColor = originalColor
            }
        }
    }

    @objc func toggleRecording(_ sender: UIButton) {
        guard let recorder = recorder else { return }
        if isRecording {
            recorder.stop()
            recordedFile = recorder.audioFile
            isRecording = false
            DispatchQueue.main.async {
                sender.setTitle("Record", for: .normal)
            }

            guard let recordedFile = recordedFile else { return }

            let alert = UIAlertController(title: "Save Recording", message: "Enter a name for your recording", preferredStyle: .alert)
            alert.addTextField { textField in
                textField.placeholder = "Recording name"
            }
            // Create the save action, initially disabled
            let saveAction = UIAlertAction(title: "Save", style: .default, handler: { [weak self] _ in
                guard let self = self else { return }
                if let name = alert.textFields?.first?.text, !name.isEmpty {
                    let fileURL = recordedFile.url
                    let newURL = fileURL.deletingLastPathComponent().appendingPathComponent("\(name).caf")
                    do {
                        if FileManager.default.fileExists(atPath: newURL.path) {
                            try FileManager.default.removeItem(at: newURL)
                        }
                        try FileManager.default.moveItem(at: fileURL, to: newURL)
                        MusicFileManager.shared.addFile(url: newURL)
                    } catch {
                        print("Failed to save recording: \(error)")
                    }
                }
            })
            saveAction.isEnabled = false
            alert.addAction(saveAction)
            alert.addAction(UIAlertAction(title: "Cancel", style: .cancel, handler: nil))
            // Observe text field changes to enable/disable save button
            if let textField = alert.textFields?.first {
                NotificationCenter.default.addObserver(forName: UITextField.textDidChangeNotification, object: textField, queue: .main) { [weak alert] _ in
                    let text = textField.text ?? ""
                    alert?.actions.first { $0.title == "Save" }?.isEnabled = !text.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
                }
            }
            DispatchQueue.main.async {
                self.present(alert, animated: true, completion: nil)
            }

        } else {
            do {
                try recorder.reset()
                try recorder.record()
                isRecording = true
                DispatchQueue.main.async {
                    sender.setTitle("Stop", for: .normal)
                }
            } catch {
                print("Failed to start recording: \(error)")
            }
        }
    }

    @objc func playRecording() {
        guard let file = recordedFile else {
            print("❌ No recorded file to play")
            return
        }
        do {
            if let player = try? AudioPlayer(file: file) {
                mixer.removeAllInputs()
                mixer.addInput(player)
                player.completionHandler = { [weak self, weak player] in
                    guard let self = self else { return }
                    if let player = player {
                        self.mixer.removeInput(player)
                    }
                    self.mixer.addInput(self.sampler)
                }
                player.start()
            } else {
                print("❌ Failed to create AudioPlayer")
            }
        } catch {
            print("❌ Failed to play recording:", error)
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
