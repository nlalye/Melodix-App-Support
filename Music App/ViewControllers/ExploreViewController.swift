//
//  ExploreViewController.swift
//  Music App
//
//  Created by Nysa Lalye on 6/25/25.
//

import UIKit
import AVFoundation
import CoreML

import Foundation
import AudioKit

// MARK: - MusicFileManager for saving/loading recordings
class NoteSequenceManager {
    static let shared = NoteSequenceManager()
    private init() {}

    struct Recording: Codable {
        let name: String
        let notes: [String]
        let date: Date
    }

    private let fileName = "recordings.json"

    private var recordings: [Recording] = []

    private var fileURL: URL? {
        let manager = FileManager.default
        guard let docs = manager.urls(for: .documentDirectory, in: .userDomainMask).first else { return nil }
        return docs.appendingPathComponent(fileName)
    }

    func loadRecordings() {
        guard let url = fileURL else { return }
        if let data = try? Data(contentsOf: url) {
            let decoder = JSONDecoder()
            if let decoded = try? decoder.decode([Recording].self, from: data) {
                recordings = decoded
            }
        }
    }

    func saveRecording(name: String, notes: [String]) {
        loadRecordings()
        let newRecording = Recording(name: name, notes: notes, date: Date())
        recordings.append(newRecording)
        saveAllRecordings()
    }

    private func saveAllRecordings() {
        guard let url = fileURL else { return }
        let encoder = JSONEncoder()
        encoder.outputFormatting = .prettyPrinted
        if let data = try? encoder.encode(recordings) {
            try? data.write(to: url)
        }
    }

    func getAllRecordings() -> [Recording] {
        loadRecordings()
        return recordings
    }
}

class ExploreViewController: UIViewController, UICollectionViewDelegate, UICollectionViewDataSource, UICollectionViewDelegateFlowLayout {

    let notePlayer = AudioKitNotePlayer()
    var collectionView: UICollectionView!
    var audioPlayer: AVAudioPlayer?
    
    // Recording
    var isRecording = false
    var recordedNotes: [String] = []
    
    // AVAudioEngine/AudioKit recording
    var engine: AudioEngine?
    var mixer: Mixer?
    var nodeRecorder: NodeRecorder?
    var recordingFileURL: URL?
    
    // Mode toggle: 0 = Note Mode, 1 = Chord Mode
    var modeControl: UISegmentedControl!
    
    // Placeholder NotesU
    let notes: [(note: String, color: UIColor, sound: String)] = [
        ("C", .systemRed, "C_piano.mp3"),
        ("D", .systemOrange, "D_piano.mp3"),
        ("E", .systemYellow, "E_piano.mp3"),
        ("F", .systemGreen, "F_piano.mp3"),
        ("G", .systemBlue, "G_piano.mp3"),
        ("A", .systemPurple, "A_piano.mp3"),
        ("B", .systemPink, "B_piano.mp3"),
        ("C'", .systemRed, "C_high_piano.mp3")
    ]
    
    // Placeholder Chords
    let chords: [(name: String, color: UIColor, sounds: [String])] = [
        ("C", .systemRed, ["C_piano.mp3", "E_piano.mp3", "G_piano.mp3"]),
        ("D", .systemOrange, ["D_piano.mp3", "F#_piano.mp3", "A_piano.mp3"]),
        ("E", .systemYellow, ["E_piano.mp3", "G#_piano.mp3", "B_piano.mp3"]),
        ("Am", .systemGreen, ["A_piano.mp3", "C_piano.mp3", "E_piano.mp3"]),
        ("G", .systemBlue, ["G_piano.mp3", "B_piano.mp3", "D_piano.mp3"]),
        ("Fmaj7", .systemPurple, ["F_piano.mp3", "A_piano.mp3", "C_piano.mp3", "E_piano.mp3"]),
        ("Dm", .systemPink, ["D_piano.mp3", "F_piano.mp3", "A_piano.mp3"]),
        ("B7", .systemTeal, ["B_piano.mp3", "D#_piano.mp3", "F#_piano.mp3", "A_piano.mp3"])
    ]


    override func viewDidLoad() {
        super.viewDidLoad()
        let engine = AudioEngine()
        let mixer = Mixer(notePlayer.node)
        engine.output = mixer
        self.engine = engine
        self.mixer = mixer

        do {
            try engine.start()
            print("✅ AudioKit engine started")
        } catch {
            print("❌ Failed to start engine:", error)
        }
        view.backgroundColor = .black // fallback color while gradient loads
        title = "Explore"
        
        setupModeControl()
        setupCollectionView()
        setupRecordingControls()
    }
    
    override func viewDidLayoutSubviews() {
        super.viewDidLayoutSubviews()
        if let sublayers = view.layer.sublayers, sublayers.first is CAGradientLayer {
            sublayers.first?.frame = view.bounds
        } else {
            let gradient = CAGradientLayer()
            gradient.frame = view.bounds
            gradient.colors = [UIColor.black.cgColor, UIColor(red: 0, green: 0.1, blue: 0.2, alpha: 1).cgColor]
            view.layer.insertSublayer(gradient, at: 0)
        }
    }
    
    // MARK: - UI Setup
    
    func setupModeControl() {
        modeControl = UISegmentedControl(items: ["Note Mode", "Chord Mode"])
        modeControl.backgroundColor = .white
        modeControl.selectedSegmentTintColor = .systemIndigo
        modeControl.setTitleTextAttributes([.foregroundColor: UIColor.black], for: .normal)
        modeControl.setTitleTextAttributes([.foregroundColor: UIColor.white], for: .selected)
        modeControl.selectedSegmentIndex = 0
        modeControl.addTarget(self, action: #selector(modeChanged), for: .valueChanged)
        modeControl.translatesAutoresizingMaskIntoConstraints = false
        view.addSubview(modeControl)

        NSLayoutConstraint.activate([
            modeControl.topAnchor.constraint(equalTo: view.safeAreaLayoutGuide.topAnchor, constant: 10),
            modeControl.centerXAnchor.constraint(equalTo: view.centerXAnchor),
            modeControl.widthAnchor.constraint(equalToConstant: 250)
        ])
    }
    
    func setupCollectionView() {
        let layout = UICollectionViewFlowLayout()
        layout.sectionInset = UIEdgeInsets(top: 20, left: 24, bottom: 20, right: 24)
        layout.minimumInteritemSpacing = 16
        layout.minimumLineSpacing = 20
        
        collectionView = UICollectionView(frame: .zero, collectionViewLayout: layout)
        collectionView.backgroundColor = .clear
        collectionView.delegate = self
        collectionView.dataSource = self
        collectionView.register(NoteTileCell.self, forCellWithReuseIdentifier: "NoteTileCell")
        collectionView.translatesAutoresizingMaskIntoConstraints = false
        
        view.addSubview(collectionView)
        
        NSLayoutConstraint.activate([
            collectionView.topAnchor.constraint(equalTo: modeControl.bottomAnchor, constant: 16),
            collectionView.leadingAnchor.constraint(equalTo: view.leadingAnchor),
            collectionView.trailingAnchor.constraint(equalTo: view.trailingAnchor),
            collectionView.bottomAnchor.constraint(equalTo: view.bottomAnchor)
        ])
    }
    
    func setupRecordingControls() {
        let recordButton = UIButton(type: .system)
        recordButton.setTitle("Record", for: .normal)
        recordButton.setTitleColor(.white, for: .normal)
        recordButton.titleLabel?.font = MusicTheme.Fonts.body
        recordButton.translatesAutoresizingMaskIntoConstraints = false
        recordButton.addTarget(self, action: #selector(toggleRecording), for: .touchUpInside)
        view.addSubview(recordButton)

        let playButton = UIButton(type: .system)
        playButton.setTitle("Play", for: .normal)
        playButton.setTitleColor(.white, for: .normal)
        playButton.titleLabel?.font = MusicTheme.Fonts.body
        playButton.translatesAutoresizingMaskIntoConstraints = false
        playButton.addTarget(self, action: #selector(playRecording), for: .touchUpInside)
        view.addSubview(playButton)

        // Constraints: recordButton (left), playButton (right)
        NSLayoutConstraint.activate([
            recordButton.bottomAnchor.constraint(equalTo: view.safeAreaLayoutGuide.bottomAnchor, constant: -16),
            recordButton.leadingAnchor.constraint(equalTo: view.leadingAnchor, constant: 24),

            playButton.bottomAnchor.constraint(equalTo: view.safeAreaLayoutGuide.bottomAnchor, constant: -16),
            playButton.trailingAnchor.constraint(equalTo: view.trailingAnchor, constant: -24)
        ])
    }
    
    // MARK: - Actions
    
    @objc func modeChanged() {
        collectionView.reloadData()
    }
    
    @objc func toggleRecording(sender: UIButton) {
        isRecording.toggle()
        if isRecording {
            recordedNotes.removeAll()
            sender.setTitle("Stop", for: .normal)
            startAudioKitRecording()
        } else {
            sender.setTitle("Record", for: .normal)
            let alert = UIAlertController(title: "Save Recording", message: "Enter a name for your recording:", preferredStyle: .alert)
            alert.addTextField { textField in
                textField.placeholder = "Recording name"
            }
            alert.addAction(UIAlertAction(title: "Save", style: .default, handler: { [weak self] _ in
                guard let self = self else { return }
                let name = alert.textFields?.first?.text?.trimmingCharacters(in: .whitespacesAndNewlines)
                let recordingName = (name?.isEmpty ?? true) ? "Untitled" : name!

                self.stopAudioKitRecording(withFileName: recordingName) { fileURL in
                    NoteSequenceManager.shared.saveRecording(name: recordingName, notes: self.recordedNotes)

                    if let fileURL = fileURL {
                        MusicFileManager.shared.addFile(url: fileURL)
                        print("✅ Saved audio file as:", fileURL.lastPathComponent)
                    } else {
                        print("❌ Failed to save recorded audio file.")
                    }
                }
            }))
            alert.addAction(UIAlertAction(title: "Cancel", style: .cancel))
            present(alert, animated: true)
        }
    }

    /// Start AudioKit/AVAudioEngine recording of the output in real-time
    private func startAudioKitRecording() {
        guard let mixer = self.mixer else { return }
        do {
            nodeRecorder = try NodeRecorder(node: mixer)
            try nodeRecorder?.reset()
            try nodeRecorder?.record()
            print("🎙️ Recording started")
        } catch {
            print("❌ Failed to start NodeRecorder:", error)
        }
    }


    private func stopAudioKitRecording(withFileName fileName: String, completion: @escaping (URL?) -> Void) {
        guard let nodeRecorder = self.nodeRecorder else {
            completion(nil)
            return
        }

        nodeRecorder.stop()

        guard let audioFile = nodeRecorder.audioFile else {
            completion(nil)
            return
        }

        let tempDir = FileManager.default.temporaryDirectory
        let safeName = fileName.replacingOccurrences(of: " ", with: "_")
        let outURL = tempDir.appendingPathComponent("\(safeName).caf")

        do {
            try FileManager.default.copyItem(at: audioFile.url, to: outURL)
            print("✅ Copied recording to:", outURL)
            completion(outURL)
        } catch {
            print("❌ Failed to copy recording:", error)
            completion(nil)
        }

        self.nodeRecorder = nil
    }
    
    @objc func playRecording() {
        for note in recordedNotes {
            if let url = Bundle.main.url(forResource: note, withExtension: nil) {
                audioPlayer = try? AVAudioPlayer(contentsOf: url)
                audioPlayer?.play()
            }
        }
    }
    
    @objc func showAISuggestion() {
        // Assume noteMapping dictionary exists: [String: Int]
        let noteMapping: [String: Int] = [
            "C_piano.mp3": 0,
            "D_piano.mp3": 1,
            "E_piano.mp3": 2,
            "F_piano.mp3": 3,
            "G_piano.mp3": 4,
            "A_piano.mp3": 5,
            "B_piano.mp3": 6,
            "C_high_piano.mp3": 7,
            "F#_piano.mp3": 8,
            "G#_piano.mp3": 9,
            "D#_piano.mp3": 10
        ]
        
        // Prepare input for CoreML model
        guard recordedNotes.count >= 3 else {
            let alert = UIAlertController(title: "Not enough notes", message: "Record at least 3 notes for AI suggestion.", preferredStyle: .alert)
            alert.addAction(UIAlertAction(title: "OK", style: .default))
            present(alert, animated: true)
            return
        }
        
        let lastNotes = recordedNotes.suffix(3)
        var inputArray = [Double]()
        for note in lastNotes {
            if let mappedValue = noteMapping[note] {
                inputArray.append(Double(mappedValue))
            } else {
                inputArray.append(0.0)
            }
        }
        
        // Convert inputArray to MLMultiArray
        guard let mlArray = try? MLMultiArray(shape: [3], dataType: .double) else { return }
        for (index, value) in inputArray.enumerated() {
            mlArray[index] = NSNumber(value: value)
        }
        
    }
    
    // MARK: - UICollectionView
    
    func collectionView(_ collectionView: UICollectionView, numberOfItemsInSection section: Int) -> Int {
        return modeControl.selectedSegmentIndex == 0 ? notes.count : chords.count
    }
    
    func collectionView(_ collectionView: UICollectionView, cellForItemAt indexPath: IndexPath) -> UICollectionViewCell {
        let cell = collectionView.dequeueReusableCell(withReuseIdentifier: "NoteTileCell", for: indexPath) as! NoteTileCell
        
        if modeControl.selectedSegmentIndex == 0 {
            let note = notes[indexPath.item]
            let colors = [note.color, note.color.withAlphaComponent(0.6)]
            cell.configure(title: note.note, colors: colors, isChord: false, textColor: .black)
        } else {
            let chord = chords[indexPath.item]
            let colors = [chord.color, chord.color.withAlphaComponent(0.6)]
            cell.configure(title: chord.name, colors: colors, isChord: true, textColor: .black)
        }
        return cell
    }
    
    func collectionView(_ collectionView: UICollectionView, didSelectItemAt indexPath: IndexPath) {
        let cell = collectionView.cellForItem(at: indexPath)
        
        // Tile animation / color flash
        UIView.animate(withDuration: 0.1, animations: {
            cell?.transform = CGAffineTransform(scaleX: 1.2, y: 1.2)
            cell?.alpha = 0.6
        }) { _ in
            UIView.animate(withDuration: 0.1) {
                cell?.transform = .identity
                cell?.alpha = 1.0
            }
        }
        
        if modeControl.selectedSegmentIndex == 0 {
            // Note mode
            let note = notes[indexPath.item]
            playSound(note.sound)
            if isRecording { recordedNotes.append(note.sound) }
        } else {
            // Chord mode
            let chord = chords[indexPath.item]
            for sound in chord.sounds {
                playSound(sound)
            }
        }
    }
    
    func playSound(_ fileName: String) {
        // Map note names to MIDI numbers
        let mapping: [String: MIDINoteNumber] = [
            "C_piano.mp3": 60,  // C4
            "D_piano.mp3": 62,
            "E_piano.mp3": 64,
            "F_piano.mp3": 65,
            "G_piano.mp3": 67,
            "A_piano.mp3": 69,
            "B_piano.mp3": 71,
            "C_high_piano.mp3": 72
        ]

        if let midiNote = mapping[fileName] {
            notePlayer.play(note: midiNote)
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.5) {
                self.notePlayer.stop()
            }
        }
    }
    
    func collectionView(_ collectionView: UICollectionView, layout collectionViewLayout: UICollectionViewLayout, sizeForItemAt indexPath: IndexPath) -> CGSize {
        let columns: CGFloat = 2
        let spacing: CGFloat = 16
        let totalSpacing = spacing * (columns - 1) + 48 // side insets: 24 left + 24 right
        let width = (collectionView.bounds.width - totalSpacing) / columns
        let adjustedHeight = width * 0.75
        return CGSize(width: width, height: adjustedHeight)
    }
}

class NoteTileCell: UICollectionViewCell {
    private let titleLabel = UILabel()
    private var gradientLayer: CAGradientLayer?

    override init(frame: CGRect) {
        super.init(frame: frame)
        contentView.layer.cornerRadius = 16
        contentView.layer.masksToBounds = true
        contentView.layer.borderWidth = 1
        contentView.layer.borderColor = UIColor.black.cgColor

        titleLabel.font = MusicTheme.Fonts.body
        titleLabel.textColor = .black
        titleLabel.translatesAutoresizingMaskIntoConstraints = false
        titleLabel.textAlignment = .center

        contentView.addSubview(titleLabel)

        NSLayoutConstraint.activate([
            titleLabel.centerXAnchor.constraint(equalTo: contentView.centerXAnchor),
            titleLabel.centerYAnchor.constraint(equalTo: contentView.centerYAnchor)
        ])
    }

    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }

    func configure(title: String, colors: [UIColor], isChord: Bool, textColor: UIColor) {
        titleLabel.text = title
        titleLabel.font = UIFont.systemFont(ofSize: 28, weight: .medium)
        titleLabel.textColor = textColor
        
        gradientLayer?.removeFromSuperlayer()
        
        // Apply gradient background
        let gradient = CAGradientLayer()
        gradient.frame = contentView.bounds
        gradient.colors = colors.map { $0.cgColor }
        gradient.startPoint = CGPoint(x: 0, y: 0)
        gradient.endPoint = CGPoint(x: 1, y: 1)
        gradient.cornerRadius = contentView.layer.cornerRadius
        contentView.layer.insertSublayer(gradient, at: 0)
        gradientLayer = gradient
    }
}

