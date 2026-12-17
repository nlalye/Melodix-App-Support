//
//  VoiceViewController.swift
//  Music App
//
//  Created by Nysa Lalye on 6/25/25.
//

import UIKit
import AVFoundation
import AudioKit
import AudioKitEX
import SoundpipeAudioKit
import AudioKitUI
import SwiftUI
import Combine

class VoiceViewController: UIViewController, AVAudioRecorderDelegate, AVAudioPlayerDelegate {

    var recordButton: UIButton!
    var playButton: UIButton!
    var saveButton: UIButton!
    var deleteButton: UIButton!
    //var generateButton: UIButton!
    var statusLabel: UILabel!

    // Audio properties
    var audioRecorder: AVAudioRecorder?
    var audioPlayer: AVAudioPlayer?
    var audioURL: URL {
        FileManager.default.temporaryDirectory.appendingPathComponent("recordedVoice.m4a")
    }

    var engine = AudioEngine()
    var player: AudioPlayer?
    var pitchShifter: PitchShifter?

    override func viewDidLoad() {
        super.viewDidLoad()
        
        let gradient = CAGradientLayer()
        gradient.frame = view.bounds
        gradient.colors = [UIColor.black.cgColor, UIColor(red: 0, green: 0.25, blue: 0.2, alpha: 1).cgColor]
        view.layer.insertSublayer(gradient, at: 0)
        view.backgroundColor = .black
        self.title = "Voice Input"
        setupUI()

        recordButton.addTarget(self, action: #selector(toggleRecording), for: .touchUpInside)
        playButton.addTarget(self, action: #selector(playRecording), for: .touchUpInside)
        saveButton.addTarget(self, action: #selector(saveRecording), for: .touchUpInside)
        deleteButton.addTarget(self, action: #selector(deleteRecording), for: .touchUpInside)
        //generateButton.addTarget(self, action: #selector(generateMusicFromVoice), for: .touchUpInside)
    }

    func setupUI() {
        view.subviews.forEach { $0.removeFromSuperview() }

        // Title label
        let instructionLabel = UILabel()
        instructionLabel.text = "Tap the button to\nstart recording"
        instructionLabel.font = UIFont(name: "DINAlternate-Bold", size: 35)
        instructionLabel.textAlignment = .center
        instructionLabel.textColor = .white
        instructionLabel.numberOfLines = 2

        // Circular button
        recordButton = UIButton(type: .system)
        let micImage = UIImage(systemName: "microphone.fill")?.withTintColor(.white, renderingMode: .alwaysOriginal)
        recordButton.setImage(micImage, for: .normal)
        recordButton.tintColor = .white
        recordButton.backgroundColor = UIColor(red: 0, green: 0.3, blue: 0.4, alpha: 1)
        recordButton.layer.cornerRadius = 80
        recordButton.clipsToBounds = true
        recordButton.translatesAutoresizingMaskIntoConstraints = false
        recordButton.widthAnchor.constraint(equalToConstant: 160).isActive = true
        recordButton.heightAnchor.constraint(equalToConstant: 160).isActive = true

        //animation
        let pulse = CABasicAnimation(keyPath: "transform.scale")
        pulse.duration = 1.0
        pulse.fromValue = 1.0
        pulse.toValue = 1.1
        pulse.timingFunction = CAMediaTimingFunction(name: .easeInEaseOut)
        pulse.autoreverses = true
        pulse.repeatCount = .infinity
        recordButton.layer.add(pulse, forKey: "pulse")

        let spacer = UIView()
        spacer.translatesAutoresizingMaskIntoConstraints = false
        spacer.heightAnchor.constraint(equalToConstant: 20).isActive = true

        let spacerBelow = UIView()
        spacerBelow.translatesAutoresizingMaskIntoConstraints = false
        spacerBelow.heightAnchor.constraint(equalToConstant: 20).isActive = true

        let spacerBetweenSaveAndStatus = UIView()
        spacerBetweenSaveAndStatus.translatesAutoresizingMaskIntoConstraints = false
        spacerBetweenSaveAndStatus.heightAnchor.constraint(equalToConstant: 30).isActive = true

        // Play button
        playButton = UIButton(type: .system)
        playButton.setTitle("Play Recording", for: .normal)
        playButton.setTitleColor(.white, for: .normal)
        playButton.titleLabel?.font = UIFont(name: "Optima-Bold", size: 30)
        playButton.isEnabled = false

        // Save button
        saveButton = UIButton(type: .system)
        saveButton.setTitle("Save Recording", for: .normal)
        saveButton.setTitleColor(.white, for: .normal)
        saveButton.titleLabel?.font = UIFont(name: "Optima-Bold", size: 30)
        saveButton.isEnabled = false

        // Delete button
        deleteButton = UIButton(type: .system)
        deleteButton.setTitle("Delete Recording", for: .normal)
        deleteButton.setTitleColor(.black, for: .normal)
        deleteButton.titleLabel?.font = UIFont(name: "Optima-Bold", size: 30)
        var deleteConfig = UIButton.Configuration.filled()
        deleteConfig.title = "Delete Recording"
        deleteConfig.baseBackgroundColor = .white
        deleteConfig.baseForegroundColor = .black
        deleteConfig.contentInsets = NSDirectionalEdgeInsets(top: 8, leading: 16, bottom: 8, trailing: 16)
        deleteButton.configuration = deleteConfig
        deleteButton.layer.cornerRadius = 12
        deleteButton.layer.shadowColor = UIColor.black.cgColor
        deleteButton.layer.shadowOpacity = 0.3
        deleteButton.layer.shadowOffset = CGSize(width: 0, height: 4)
        deleteButton.layer.shadowRadius = 6
        deleteButton.isHidden = true

        // Status label
        statusLabel = UILabel()
        statusLabel.text = "Ready to record"
        statusLabel.textAlignment = .center
        statusLabel.textColor = .white
        statusLabel.font = UIFont(name: "DINAlternate-Regular", size: 20)

        // Stack
        let stack = UIStackView(arrangedSubviews: [
            instructionLabel,
            spacer,
            recordButton,
            spacerBelow,
            playButton,
            saveButton,
            deleteButton,
            spacerBetweenSaveAndStatus,
            statusLabel
        ])
        stack.axis = .vertical
        stack.spacing = 10
        stack.alignment = .center
        stack.translatesAutoresizingMaskIntoConstraints = false

        view.addSubview(stack)
        NSLayoutConstraint.activate([
            stack.centerXAnchor.constraint(equalTo: view.centerXAnchor),
            stack.centerYAnchor.constraint(equalTo: view.centerYAnchor),
            stack.widthAnchor.constraint(equalTo: view.widthAnchor, multiplier: 0.85),
        ])

        recordButton.addTarget(self, action: #selector(toggleRecording), for: .touchUpInside)
    }

    @objc func toggleRecording() {
        if let recorder = audioRecorder, recorder.isRecording {
            recorder.stop()
            audioRecorder = nil
            let micImage = UIImage(systemName: "microphone.fill")?.withTintColor(.white, renderingMode: .alwaysOriginal)
            recordButton.setImage(micImage, for: .normal)
            playButton.isEnabled = true
            saveButton.isEnabled = true
            deleteButton.isHidden = false
            //generateButton.isEnabled = true
            statusLabel.text = "Recording completed"
            //Add recorded audio file to MusicFileManager.shared
            MusicFileManager.shared.addFile(url: audioURL)
        } else {
            startRecording()
        }
    }

    func startRecording() {
        let settings: [String: Any] = [
            AVFormatIDKey: Int(kAudioFormatMPEG4AAC),
            AVSampleRateKey: 12000,
            AVNumberOfChannelsKey: 1,
            AVEncoderAudioQualityKey: AVAudioQuality.high.rawValue
        ]

        let session = AVAudioSession.sharedInstance()
        try? session.setCategory(.playAndRecord, mode: .default)
        try? session.setActive(true)

        audioRecorder = try? AVAudioRecorder(url: audioURL, settings: settings)
        audioRecorder?.delegate = self
        audioRecorder?.record()
        let stopImage = UIImage(systemName: "stop.fill")?.withTintColor(.white, renderingMode: .alwaysOriginal)
        recordButton.setImage(stopImage, for: .normal)
        playButton.isEnabled = false
        saveButton.isEnabled = false
        deleteButton.isHidden = true
        //generateButton.isEnabled = false
        statusLabel.text = "Recording..."
    }

    @objc func playRecording() {
        audioPlayer = try? AVAudioPlayer(contentsOf: audioURL)
        audioPlayer?.delegate = self
        audioPlayer?.play()
        statusLabel.text = "Playing recording"
    }

    @objc func saveRecording() {
        let alert = UIAlertController(title: "Save Recording", message: "Enter a filename", preferredStyle: .alert)
        var saveAction: UIAlertAction!
        alert.addTextField { textField in
            textField.placeholder = "Filename"
            // Add target to enable/disable save action based on text field input
            textField.addTarget(self, action: #selector(self.filenameTextChanged(_:)), for: .editingChanged)
        }
        let cancelAction = UIAlertAction(title: "Cancel", style: .cancel, handler: nil)
        saveAction = UIAlertAction(title: "Save", style: .default, handler: { [weak self, weak alert] _ in
            guard let self = self else { return }
            if let filename = alert?.textFields?.first?.text, !filename.isEmpty {
                MusicFileManager.shared.saveTemporaryRecording(as: filename)
                self.statusLabel.text = "Saved as \(filename)"
            } else {
                self.statusLabel.text = "Save cancelled: filename empty"
            }
        })
        saveAction.isEnabled = false // Disabled until non-empty filename entered
        alert.addAction(cancelAction)
        alert.addAction(saveAction)
        // Store reference for enabling action in selector
        objc_setAssociatedObject(alert, &AssociatedKeys.saveActionKey, saveAction, .OBJC_ASSOCIATION_RETAIN_NONATOMIC)
        present(alert, animated: true, completion: nil)
    }

    private struct AssociatedKeys {
        static var saveActionKey = "saveActionKey"
    }

    @objc private func filenameTextChanged(_ textField: UITextField) {
        // Find the alert controller
        if let alert = self.presentedViewController as? UIAlertController,
           let saveAction = objc_getAssociatedObject(alert, &AssociatedKeys.saveActionKey) as? UIAlertAction {
            let text = textField.text ?? ""
            saveAction.isEnabled = !text.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
        }
    }

    @objc func generateMusicFromVoice() {
        /*
        statusLabel.text = "Generating music from voice..."

        DispatchQueue.main.asyncAfter(deadline: .now() + 2.0) {
            do {
                let file = try AVAudioFile(forReading: self.audioURL)
                self.player = AudioPlayer(file: file)
                self.pitchShifter = PitchShifter(self.player!)
                self.engine.output = self.pitchShifter
                try self.engine.start()
                self.player?.play()
                self.statusLabel.text = "Playing AI-enhanced music"
            } catch {
                self.statusLabel.text = "Error playing generated music"
                print("Error: \(error)")
            }
        }
        */
    }

    @objc func deleteRecording() {
        do {
            try FileManager.default.removeItem(at: audioURL)
            statusLabel.text = "Recording deleted"
            playButton.isEnabled = false
            saveButton.isEnabled = false
            deleteButton.isHidden = true
        } catch {
            statusLabel.text = "Failed to delete recording"
            print("Error deleting: \(error)")
        }
    }
}
