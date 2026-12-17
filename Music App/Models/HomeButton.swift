//
//  HomeButton.swift
//  Music App
//
//  Created by Nysa Lalye on 6/25/25.
//

import UIKit

class HomeButton: UIButton {
    private let patternImageView = UIImageView()
    private let titleLbl = UILabel()
    private let contentStack = UIStackView()
    private var gradientLayer: CAGradientLayer?
    private var gradientColors: [UIColor] = []
    
    
    init(title: String, gradientColors: [UIColor], pattern: UIImage?) {
        super.init(frame: .zero)
        
        self.gradientColors = gradientColors
        
        // Base styling
        clipsToBounds = true
        
        // Title setup
        titleLbl.text = title
        titleLbl.font = MusicTheme.Fonts.body
        titleLbl.textColor = .black
        titleLbl.textAlignment = .center
        
        // Image setup
        if let pattern = pattern {
            patternImageView.image = pattern
            patternImageView.contentMode = .scaleAspectFit
        }
        
        // Stack view: title above image, centered in button
        contentStack.axis = .vertical
        contentStack.alignment = .center
        contentStack.spacing = 8
        contentStack.translatesAutoresizingMaskIntoConstraints = false
        
        contentStack.addArrangedSubview(titleLbl)
        if pattern != nil {
            contentStack.addArrangedSubview(patternImageView)
            patternImageView.translatesAutoresizingMaskIntoConstraints = false
            patternImageView.widthAnchor.constraint(equalToConstant: 40).isActive = true
            patternImageView.heightAnchor.constraint(equalToConstant: 40).isActive = true
        }
        
        addSubview(contentStack)
        
        // Center stack inside the button
        NSLayoutConstraint.activate([
            contentStack.centerXAnchor.constraint(equalTo: centerXAnchor),
            contentStack.centerYAnchor.constraint(equalTo: centerYAnchor)
        ])
        
        translatesAutoresizingMaskIntoConstraints = false
        NSLayoutConstraint.activate([
            widthAnchor.constraint(equalToConstant: 200),
            heightAnchor.constraint(equalToConstant: 200)
        ])
        
        // Disable user interaction on subviews so taps pass through to the button
        contentStack.isUserInteractionEnabled = false
        patternImageView.isUserInteractionEnabled = false
        titleLbl.isUserInteractionEnabled = false
        
        setupTapAnimation()
    }
    
    required init?(coder: NSCoder) {
        super.init(coder: coder)
        setupTapAnimation()
    }
    
    override func layoutSubviews() {
        super.layoutSubviews()
        layer.cornerRadius = bounds.width / 2
        
        // Apply gradient
        gradientLayer?.removeFromSuperlayer()
        let gradient = CAGradientLayer()
        gradient.frame = bounds
        gradient.colors = gradientColors.map { $0.cgColor }
        gradient.startPoint = CGPoint(x: 0, y: 0)
        gradient.endPoint = CGPoint(x: 1, y: 1)
        gradient.cornerRadius = layer.cornerRadius
        layer.insertSublayer(gradient, at: 0)
        gradientLayer = gradient
        
        layer.borderWidth = 2
        layer.borderColor = UIColor.black.cgColor
        
        // Ensure user interaction remains disabled on subviews
        contentStack.isUserInteractionEnabled = false
        patternImageView.isUserInteractionEnabled = false
        titleLbl.isUserInteractionEnabled = false
    }
    
    // MARK: - Tap Animation & Haptic Feedback
    private func setupTapAnimation() {
        addTarget(self, action: #selector(scaleDown), for: .touchDown)
        addTarget(self, action: #selector(scaleUp), for: [.touchUpInside, .touchUpOutside, .touchCancel])
    }

    @objc private func scaleDown() {
        UIView.animate(withDuration: 0.1) {
            self.transform = CGAffineTransform(scaleX: 0.9, y: 0.9)
        }
    }

    @objc private func scaleUp() {
        let generator = UIImpactFeedbackGenerator(style: .light)
        generator.impactOccurred()
        UIView.animate(withDuration: 0.2,
                       delay: 0,
                       usingSpringWithDamping: 0.5,
                       initialSpringVelocity: 3,
                       options: .curveEaseOut,
                       animations: {
                           self.transform = .identity
                       })
    }
}
