//
//  ImportViewController.swift
//  Music App
//
//  Created by Nysa Lalye on 6/25/25.
//

import UIKit
import UniformTypeIdentifiers
import AVFoundation

class ImportViewController: UIViewController, UIDocumentPickerDelegate, UITableViewDataSource, UITableViewDelegate {

    let tableView = UITableView()
    var audioPlayer: AVAudioPlayer?
    var importedNotes: [String] = []

    override func viewDidLoad() {
        super.viewDidLoad()
        view.backgroundColor = .black // optional fallback color while gradient loads
        title = "Audio Files"

        navigationItem.rightBarButtonItem = UIBarButtonItem(barButtonSystemItem: .add, target: self, action: #selector(importAudio))

        tableView.translatesAutoresizingMaskIntoConstraints = false
        tableView.dataSource = self
        tableView.delegate = self
        tableView.register(UITableViewCell.self, forCellReuseIdentifier: "cell")
        tableView.separatorStyle = .none
        tableView.backgroundColor = .clear
        tableView.backgroundView = nil

        view.addSubview(tableView)

        NSLayoutConstraint.activate([
            tableView.topAnchor.constraint(equalTo: view.safeAreaLayoutGuide.topAnchor),
            tableView.bottomAnchor.constraint(equalTo: view.bottomAnchor),
            tableView.leadingAnchor.constraint(equalTo: view.leadingAnchor),
            tableView.trailingAnchor.constraint(equalTo: view.trailingAnchor)
        ])
    }

    override func viewDidLayoutSubviews() {
        super.viewDidLayoutSubviews()
        // Remove existing gradient if any
        view.layer.sublayers?
            .filter { $0 is CAGradientLayer }
            .forEach { $0.removeFromSuperlayer() }
        // Apply gradient
        let gradient = CAGradientLayer()
        gradient.frame = view.bounds
        gradient.colors = [
            UIColor.black.cgColor,
            UIColor(red: 0, green: 0.1, blue: 0.2, alpha: 1).cgColor
        ]
        gradient.startPoint = CGPoint(x: 0, y: 0)
        gradient.endPoint = CGPoint(x: 1, y: 1)
        view.layer.insertSublayer(gradient, at: 0)
    }

    override func viewWillAppear(_ animated: Bool) {
        super.viewWillAppear(animated)
        
        tableView.reloadData()
    }

    @objc func importAudio() {
        let types = [UTType.audio]
        let picker = UIDocumentPickerViewController(forOpeningContentTypes: types, asCopy: true)
        picker.delegate = self
        present(picker, animated: true, completion: nil)
    }

    func documentPicker(_ controller: UIDocumentPickerViewController, didPickDocumentsAt urls: [URL]) {
        guard let selectedURL = urls.first else { return }
        MusicFileManager.shared.addFile(url: selectedURL)
        dismiss(animated: true) {
            self.tableView.reloadData()
        }
    }

    // MARK: - Table View
    
    func filteredFiles() -> [MusicFile] {
        return MusicFileManager.shared.files.filter { $0.url.lastPathComponent != "recordedVoice.m4a" }
    }

    func tableView(_ tableView: UITableView, numberOfRowsInSection section: Int) -> Int {
        return filteredFiles().count
    }

    func tableView(_ tableView: UITableView, cellForRowAt indexPath: IndexPath) -> UITableViewCell {
        let file = filteredFiles()[indexPath.row]
        let cell = tableView.dequeueReusableCell(withIdentifier: "cell", for: indexPath)
        cell.textLabel?.text = file.name
        cell.textLabel?.textColor = .white
        cell.textLabel?.font = UIFont(name: "Optima-Bold", size: 18)
        cell.textLabel?.textAlignment = .left

        // Style background to complement gradient
        cell.backgroundColor = UIColor(white: 0, alpha: 0.2) // dark translucent
        cell.layer.cornerRadius = 12
        cell.layer.masksToBounds = false
        cell.layer.shadowColor = UIColor.black.cgColor
        cell.layer.shadowOpacity = 0.3
        cell.layer.shadowOffset = CGSize(width: 0, height: 4)
        cell.layer.shadowRadius = 6
        cell.selectionStyle = .none

        // Animate appearance
        cell.alpha = 0
        UIView.animate(withDuration: 0.3) {
            cell.alpha = 1
        }

        return cell
    }

    func tableView(_ tableView: UITableView, didSelectRowAt indexPath: IndexPath) {
        let file = MusicFileManager.shared.files[indexPath.row]
        print("Playing file: \(file.name)")
        tableView.deselectRow(at: indexPath, animated: true)

        // Scale animation
        let cell = tableView.cellForRow(at: indexPath)
        UIView.animate(withDuration: 0.2,
                       animations: {
                           cell?.transform = CGAffineTransform(scaleX: 1.03, y: 1.03)
                       }, completion: { _ in
                           UIView.animate(withDuration: 0.2) {
                               cell?.transform = .identity
                           }
                       })

        do {
            audioPlayer = try AVAudioPlayer(contentsOf: file.url)
            audioPlayer?.prepareToPlay()
            audioPlayer?.play()
        } catch {
            print("Playback error: \(error)")
        }
    }
    
    func preloadSampleFiles() {
        let sampleFilenames = ["sample1.m4a", "sample2.m4a"]
        for name in sampleFilenames {
            if let url = Bundle.main.url(forResource: name, withExtension: nil) {
                // Prevent duplicates
                if !MusicFileManager.shared.files.contains(where: { $0.url == url }) {
                    MusicFileManager.shared.addFile(url: url)
                }
            }
        }
    }

    // Enable swipe-to-delete for table view rows
    func tableView(_ tableView: UITableView, commit editingStyle: UITableViewCell.EditingStyle, forRowAt indexPath: IndexPath) {
        if editingStyle == .delete {
            let file = filteredFiles()[indexPath.row]
            if let index = MusicFileManager.shared.files.firstIndex(where: { $0.url == file.url }) {
                MusicFileManager.shared.removeFile(at: index)
                tableView.deleteRows(at: [indexPath], with: .automatic)
            }
        }
    }
}

    func tableView(_ tableView: UITableView, heightForRowAt indexPath: IndexPath) -> CGFloat {
        return 85
    }


    func tableView(_ tableView: UITableView, heightForFooterInSection section: Int) -> CGFloat {
        return 16
    }
