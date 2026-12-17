//
//  GuitarViewController.swift
//  Music App
//
//  Created by Nysa Lalye on 9/7/25.
//

import UIKit
import AudioKit
import AudioKitEX
import AVFoundation
import SoundpipeAudioKit

class GuitarViewController: UIViewController {
    private let sampler = AppleSampler()
    private let engine = AudioEngine()
    private var nodeRecorder: NodeRecorder?
    private var mixer: Mixer!
    private var isRecording = false
    private var recordedAudioURL: URL?

    private let recordButton: UIButton = {
        let button = UIButton(type: .system)
        button.setTitle("Start Recording", for: .normal)
        button.titleLabel?.font = UIFont.systemFont(ofSize: 20, weight: .bold)
        button.setTitleColor(.white, for: .normal)
        button.backgroundColor = .clear
        button.layer.cornerRadius = 30
        button.layer.shadowColor = UIColor.black.cgColor
        button.layer.shadowOpacity = 0.5
        button.layer.shadowOffset = CGSize(width: 0, height: 5)
        button.layer.shadowRadius = 8
        button.translatesAutoresizingMaskIntoConstraints = false
        return button
    }()

    private let playbackButton: UIButton = {
        let button = UIButton(type: .system)
        button.setTitle("Play Recording", for: .normal)
        button.titleLabel?.font = UIFont.systemFont(ofSize: 20, weight: .bold)
        button.setTitleColor(.white, for: .normal)
        button.backgroundColor = .clear
        button.layer.cornerRadius = 30
        button.layer.shadowColor = UIColor.black.cgColor
        button.layer.shadowOpacity = 0.5
        button.layer.shadowOffset = CGSize(width: 0, height: 5)
        button.layer.shadowRadius = 8
        button.translatesAutoresizingMaskIntoConstraints = false
        return button
    }()

    override func viewDidLoad() {
        super.viewDidLoad()
        view.backgroundColor = .systemBackground
        title = "Guitar"
        setupGradientBackground()

        DispatchQueue.main.async { [weak self] in
            guard let self = self else { return }
            // Setup AudioKit on main thread
            self.mixer = Mixer(self.sampler)
            self.engine.output = self.mixer

            do {
                print("🎹 Attempting to load FluidR3_GM.sf2...")
                try self.sampler.loadSoundFont("FluidR3_GM", preset: 24, bank: 0)
                try self.engine.start()
                print("🎸 AudioKit engine started with guitar sound (preset 24 - nylon guitar).")
            } catch {
                print("❌ Error loading soundfont or starting engine: \(error)")
            }
        }
        // Create UI
        setupUI()
    }

    private func setupGradientBackground() {
        let gradientLayer = CAGradientLayer()
        gradientLayer.colors = [UIColor.black.cgColor, UIColor.brown.cgColor]
        gradientLayer.locations = [0.0, 1.0]
        gradientLayer.frame = view.bounds
        view.layer.insertSublayer(gradientLayer, at: 0)
    }

    private func setupUI() {
        let stringNames = ["Low E", "A", "D", "G", "B", "High E"]
        let stackView = UIStackView()
        stackView.axis = .vertical
        stackView.spacing = 10
        stackView.translatesAutoresizingMaskIntoConstraints = false
        view.addSubview(stackView)

        for name in stringNames {
            let button = UIButton(type: .system)
            button.setTitle(name, for: .normal)
            button.titleLabel?.font = UIFont.systemFont(ofSize: 24, weight: .semibold)
            button.setTitleColor(.white, for: .normal)
            button.backgroundColor = .clear
            button.layer.borderColor = UIColor.white.cgColor
            button.layer.borderWidth = 1.0
            button.layer.cornerRadius = 30
            button.heightAnchor.constraint(equalToConstant: 60).isActive = true
            button.addTarget(self, action: #selector(playNote(_:)), for: .touchUpInside)
            stackView.addArrangedSubview(button)
        }

        view.addSubview(recordButton)
        recordButton.addTarget(self, action: #selector(toggleRecording), for: .touchUpInside)

        view.addSubview(playbackButton)
        playbackButton.addTarget(self, action: #selector(playRecording), for: .touchUpInside)

        NSLayoutConstraint.activate([
            stackView.centerXAnchor.constraint(equalTo: view.centerXAnchor),
            stackView.centerYAnchor.constraint(equalTo: view.centerYAnchor, constant: -60),
            stackView.widthAnchor.constraint(equalToConstant: 220),

            recordButton.topAnchor.constraint(equalTo: stackView.bottomAnchor, constant: 40),
            recordButton.centerXAnchor.constraint(equalTo: view.centerXAnchor),
            recordButton.widthAnchor.constraint(equalToConstant: 220),
            recordButton.heightAnchor.constraint(equalToConstant: 60),

            playbackButton.topAnchor.constraint(equalTo: recordButton.bottomAnchor, constant: 10),
            playbackButton.centerXAnchor.constraint(equalTo: view.centerXAnchor),
            playbackButton.widthAnchor.constraint(equalToConstant: 220),
            playbackButton.heightAnchor.constraint(equalToConstant: 60),
        ])
    }

    // 🎸 Mapping of string names to MIDI notes
    let stringToNote: [String: MIDINoteNumber] = [
        "Low E": 40, "A": 45, "D": 50, "G": 55, "B": 59, "High E": 64
    ]

    @objc func playNote(_ sender: UIButton) {
        guard let title = sender.currentTitle, let midiNote = stringToNote[title] else { return }
        do {
            try sampler.play(noteNumber: midiNote, velocity: 100, channel: 0)
        } catch {
            print("❌ Failed to play guitar note:", error)
        }
    }

    @objc func toggleRecording() {
        isRecording.toggle()
        if isRecording {
            recordButton.setTitle("Stop Recording", for: .normal)
            startRecording()
        } else {
            recordButton.setTitle("Start Recording", for: .normal)
            stopRecording()
        }
    }

    private func startRecording() {
        do {
            nodeRecorder = try NodeRecorder(node: mixer)
            try nodeRecorder?.reset()
            try nodeRecorder?.record()
            print("🎙️ Recording started")
        } catch {
            print("❌ Failed to start recording:", error)
        }
    }

    private func stopRecording() {
        nodeRecorder?.stop()
        guard let audioFile = nodeRecorder?.audioFile else { return }

        let tempDir = FileManager.default.temporaryDirectory
        let fileURL = tempDir.appendingPathComponent("GuitarRecording_\(UUID().uuidString).caf")

        do {
            try FileManager.default.copyItem(at: audioFile.url, to: fileURL)
            promptForFilenameAndSave(url: fileURL)
        } catch {
            print("❌ Failed to save recording:", error)
        }

        nodeRecorder = nil
    }

    private func promptForFilenameAndSave(url: URL) {
        let alert = UIAlertController(title: "Save Recording", message: "Enter a name for your recording:", preferredStyle: .alert)
        alert.addTextField { textField in
            textField.placeholder = "MyGuitarRecording"
            // We'll add a target below after Save action is created
        }
        // Create the Save action, but keep a reference so we can enable/disable it
        let saveAction = UIAlertAction(title: "Save", style: .default, handler: { _ in
            let filename = alert.textFields?.first?.text?.trimmingCharacters(in: .whitespacesAndNewlines) ?? "MyGuitarRecording"
            let safeName = filename.isEmpty ? "MyGuitarRecording" : filename
            let newURL = self.saveRecordingToDocuments(from: url, withName: safeName)
            if let finalURL = newURL {
                MusicFileManager.shared.addFile(url: finalURL)
                self.recordedAudioURL = finalURL
            }
        })
        saveAction.isEnabled = false // Initially disabled
        alert.addAction(saveAction)
        alert.addAction(UIAlertAction(title: "Cancel", style: .cancel))
        // Add target to text field to enable Save only when text is non-empty
        if let textField = alert.textFields?.first {
            textField.addTarget(self, action: #selector(filenameTextFieldDidChange(_:)), for: .editingChanged)
        }
        // Store a reference to the alert so we can access it in the selector
        objc_setAssociatedObject(self, &AssociatedKeys.saveAlert, alert, .OBJC_ASSOCIATION_RETAIN_NONATOMIC)
        objc_setAssociatedObject(self, &AssociatedKeys.saveAction, saveAction, .OBJC_ASSOCIATION_RETAIN_NONATOMIC)
        present(alert, animated: true)
    }

    // Helper keys for objc_setAssociatedObject
    private struct AssociatedKeys {
        static var saveAlert = "saveAlert"
        static var saveAction = "saveAction"
    }

    @objc private func filenameTextFieldDidChange(_ textField: UITextField) {
        guard
            let alert = objc_getAssociatedObject(self, &AssociatedKeys.saveAlert) as? UIAlertController,
            let saveAction = objc_getAssociatedObject(self, &AssociatedKeys.saveAction) as? UIAlertAction
        else { return }
        let text = textField.text?.trimmingCharacters(in: .whitespacesAndNewlines) ?? ""
        saveAction.isEnabled = !text.isEmpty
    }

    private func saveRecordingToDocuments(from tempURL: URL, withName name: String) -> URL? {
        let fileName = name.hasSuffix(".caf") ? name : name + ".caf"
        let docsDir = FileManager.default.urls(for: .documentDirectory, in: .userDomainMask).first!
        let destURL = docsDir.appendingPathComponent(fileName)
        do {
            if FileManager.default.fileExists(atPath: destURL.path) {
                try FileManager.default.removeItem(at: destURL)
            }
            try FileManager.default.copyItem(at: tempURL, to: destURL)
            return destURL
        } catch {
            print("❌ Failed to save recording:", error)
            return nil
        }
    }

    @objc func playRecording() {
        guard let url = recordedAudioURL else {
            print("❌ No recording available to play.")
            return
        }
        do {
            let player = try AVAudioPlayer(contentsOf: url)
            player.prepareToPlay()
            player.play()
        } catch {
            print("❌ Failed to play recording:", error)
        }
    }

    deinit {
        do {
            nodeRecorder?.stop()
            if engine.avEngine.isRunning {
                engine.stop()
            }
            print("🧹 Cleaned up AudioKit resources")
        } catch {
            print("Error during AudioKit cleanup: \(error)")
        }
    }
}
