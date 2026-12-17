//
//  HomeViewController.swift
//  Music App
//
//  Created by Nysa Lalye on 6/25/25.
//

import UIKit

class HomeViewController: UIViewController {
    
    private let buttonFont = UIFont(name: "Optima-Medium", size: 16)
    
    override func viewDidLoad() {
        super.viewDidLoad()
        
        self.title = "Menu"
        let gradient = CAGradientLayer()
        gradient.frame = view.bounds
        gradient.colors = [UIColor.black.cgColor, UIColor(red: 0, green: 0.1, blue: 0.2, alpha: 1).cgColor]
        view.layer.insertSublayer(gradient, at: 0)
        view.backgroundColor = .black
        navigationController?.navigationBar.titleTextAttributes = [.foregroundColor: UIColor.white]
        
        // Create buttons
        let voiceButton = HomeButton(title: "Voice", gradientColors: [UIColor.systemTeal, UIColor.systemGreen], pattern: UIImage(named: "microphone"))
        let audioButton = HomeButton(title: "Audio Files", gradientColors: [UIColor.systemBlue, UIColor.systemTeal], pattern: UIImage(named: "audio files"))
        let exploreButton = HomeButton(title: "Explore", gradientColors: [UIColor.systemPurple, UIColor.systemIndigo], pattern: UIImage(named: "explore"))
        let instrumentsButton = HomeButton(title: "Instruments", gradientColors: [UIColor.systemIndigo, UIColor.systemBlue], pattern: UIImage(named: "instruments"))
        
        voiceButton.titleLabel?.font = MusicTheme.Fonts.body
        audioButton.titleLabel?.font = MusicTheme.Fonts.body
        exploreButton.titleLabel?.font = MusicTheme.Fonts.body
        instrumentsButton.titleLabel?.font = MusicTheme.Fonts.body
        
        // Assign actions
        voiceButton.addTarget(self, action: #selector(openVoice), for: .touchUpInside)
        audioButton.addTarget(self, action: #selector(openAudio), for: .touchUpInside)
        exploreButton.addTarget(self, action: #selector(openExplore), for: .touchUpInside)
        instrumentsButton.addTarget(self, action: #selector(openInstruments), for: .touchUpInside)
        
        // Add touch-based pop-out animation
        let buttons = [voiceButton, audioButton, exploreButton, instrumentsButton]
        for button in buttons {
            button.addTarget(self, action: #selector(buttonTouchDown(_:)), for: .touchDown)
            button.addTarget(self, action: #selector(buttonTouchUp(_:)), for: [.touchUpInside, .touchUpOutside, .touchCancel])
        }
        
        // StackView to arrange vertically
        let stackView = UIStackView(arrangedSubviews: [voiceButton, audioButton, exploreButton, instrumentsButton])
        stackView.axis = .vertical
        stackView.spacing = -50 // more clean spacing between buttons
        stackView.translatesAutoresizingMaskIntoConstraints = false
        view.addSubview(stackView)
        
        // Constraints
        NSLayoutConstraint.activate([
            stackView.centerXAnchor.constraint(equalTo: view.centerXAnchor),
            stackView.centerYAnchor.constraint(equalTo: view.centerYAnchor, constant: 20),
            voiceButton.widthAnchor.constraint(equalToConstant: 210),
            voiceButton.heightAnchor.constraint(equalTo: voiceButton.widthAnchor),
            audioButton.widthAnchor.constraint(equalTo: voiceButton.widthAnchor),
            audioButton.heightAnchor.constraint(equalTo: audioButton.widthAnchor),
            exploreButton.widthAnchor.constraint(equalTo: voiceButton.widthAnchor),
            exploreButton.heightAnchor.constraint(equalTo: exploreButton.widthAnchor),
            instrumentsButton.widthAnchor.constraint(equalTo: voiceButton.widthAnchor),
            instrumentsButton.heightAnchor.constraint(equalTo: instrumentsButton.widthAnchor)
        ])
    }
    
    override func viewWillAppear(_ animated: Bool) {
        super.viewWillAppear(animated)
        navigationController?.setNavigationBarHidden(false, animated: false)
    }
    
    override func viewDidAppear(_ animated: Bool) {
        super.viewDidAppear(animated)
    }
    
    @objc private func openVoice() {
        let vc = VoiceViewController()
        navigationController?.pushViewController(vc, animated: true)
    }
    
    @objc private func openAudio() {
        let vc = ImportViewController()
        navigationController?.pushViewController(vc, animated: true)
    }
    
    @objc private func openExplore() {
        let vc = ExploreViewController()
        navigationController?.pushViewController(vc, animated: true)
    }
    
    @objc private func openInstruments() {
        let vc = InstrumentsViewController()
        navigationController?.pushViewController(vc, animated: true)
    }
    @objc private func buttonTouchDown(_ sender: UIButton) {
        UIView.animate(withDuration: 0.2) {
            sender.transform = CGAffineTransform(scaleX: 1.1, y: 1.1)
            sender.layer.zPosition = 1
        }
    }

    @objc private func buttonTouchUp(_ sender: UIButton) {
        UIView.animate(withDuration: 0.2) {
            sender.transform = .identity
            sender.layer.zPosition = 0
        }
    }
}
