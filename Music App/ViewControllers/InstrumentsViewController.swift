//
//  InstrumentsViewController.swift
//  Music App
//
//  Created by Nysa Lalye on 6/25/25.
//

import UIKit
import AVFoundation

class InstrumentsViewController: UIViewController, UICollectionViewDelegate, UICollectionViewDataSource, UICollectionViewDelegateFlowLayout {

    var collectionView: UICollectionView!
    var audioPlayer: AVAudioPlayer?

    // Instrument data: name and imageName
    let instruments: [(name: String, imageName: String)] = [
        ("Flute", "flute"),
        ("Guitar", "g1"),
        ("Drums", "drums1"),
        ("Violin", "violin1")
    ]

    override func viewDidLoad() {
        super.viewDidLoad()
        let gradient = CAGradientLayer()
        gradient.frame = view.bounds
        gradient.colors = [
            UIColor.black.cgColor,
            UIColor(red: 0.2, green: 0.1, blue: 0, alpha: 1).cgColor,
            UIColor(red: 0.6, green: 0.3, blue: 0, alpha: 1).cgColor
        ]
        gradient.startPoint = CGPoint(x: 0, y: 0)
        gradient.endPoint = CGPoint(x: 1, y: 1)
        view.layer.insertSublayer(gradient, at: 0)

        title = "Instruments"

        let layout = UICollectionViewFlowLayout()
        layout.sectionInset = UIEdgeInsets(top: 20, left: 20, bottom: 20, right: 20)
        layout.minimumInteritemSpacing = 16
        layout.minimumLineSpacing = 24 // increase vertical spacing between rows

        collectionView = UICollectionView(frame: view.bounds, collectionViewLayout: layout)
        collectionView.backgroundColor = .clear
        collectionView.delegate = self
        collectionView.dataSource = self
        collectionView.register(InstrumentCell.self, forCellWithReuseIdentifier: "InstrumentCell")
        collectionView.autoresizingMask = [.flexibleWidth, .flexibleHeight]
        view.addSubview(collectionView)
    }

    // MARK: - UICollectionViewDataSource
    func collectionView(_ collectionView: UICollectionView, numberOfItemsInSection section: Int) -> Int {
        return instruments.count
    }

    func collectionView(_ collectionView: UICollectionView, cellForItemAt indexPath: IndexPath) -> UICollectionViewCell {
        let cell = collectionView.dequeueReusableCell(withReuseIdentifier: "InstrumentCell", for: indexPath) as! InstrumentCell
        let (name, imageName) = instruments[indexPath.item]
        cell.configure(name: name, imageName: imageName)
        return cell
    }

    // MARK: - UICollectionViewDelegate
    func collectionView(_ collectionView: UICollectionView, didSelectItemAt indexPath: IndexPath) {
        let (name, _) = instruments[indexPath.item]
        
        switch name {
        case "Flute":
            navigationController?.pushViewController(FluteViewController(), animated: true)
        case "Guitar":
            navigationController?.pushViewController(GuitarViewController(), animated: true)
        case "Drums":
            navigationController?.pushViewController(DrumsViewController(), animated: true)
        case "Violin":
            navigationController?.pushViewController(ViolinViewController(), animated: true)
        default:
            break
        }
    }

    // MARK: - UICollectionViewDelegateFlowLayout
    func collectionView(_ collectionView: UICollectionView, layout collectionViewLayout: UICollectionViewLayout, sizeForItemAt indexPath: IndexPath) -> CGSize {
        let width = (view.frame.width - 56) / 2 // 20 left + 20 right + 16 spacing = 56
        let height = width * 1.3
        return CGSize(width: width, height: height)
    }
}

class InstrumentCell: UICollectionViewCell {
    let nameLabel = UILabel()
    let instrumentImageView = UIImageView()

    override init(frame: CGRect) {
        super.init(frame: frame)
        contentView.layer.cornerRadius = 16
        contentView.layer.borderColor = UIColor.white.withAlphaComponent(0.3).cgColor
        contentView.layer.borderWidth = 1
        contentView.backgroundColor = UIColor(white: 1.0, alpha: 0.08)
        contentView.clipsToBounds = false
        contentView.layer.shadowColor = UIColor.black.cgColor
        contentView.layer.shadowOpacity = 0.25
        contentView.layer.shadowOffset = CGSize(width: 0, height: 2)
        contentView.layer.shadowRadius = 4

        instrumentImageView.image = UIImage(named: "g1") // Placeholder system image
        instrumentImageView.contentMode = .scaleAspectFill
        instrumentImageView.translatesAutoresizingMaskIntoConstraints = false
        contentView.addSubview(instrumentImageView)

        //nameLabel.font = UIFont(name: "SnellRoundhand", size: 22)
        nameLabel.font = UIFont(name: "Savoye LET", size: 40)
        nameLabel.textAlignment = .center
        nameLabel.textColor = .white
        nameLabel.translatesAutoresizingMaskIntoConstraints = false
        contentView.addSubview(nameLabel)
        

        NSLayoutConstraint.activate([
            instrumentImageView.centerXAnchor.constraint(equalTo: contentView.centerXAnchor),
            instrumentImageView.topAnchor.constraint(equalTo: contentView.topAnchor, constant: 30),
            instrumentImageView.widthAnchor.constraint(equalTo: contentView.widthAnchor, multiplier: 0.6),
            instrumentImageView.heightAnchor.constraint(equalTo: instrumentImageView.widthAnchor),

            nameLabel.leadingAnchor.constraint(equalTo: contentView.leadingAnchor, constant: 10),
            nameLabel.trailingAnchor.constraint(equalTo: contentView.trailingAnchor, constant: -10),
            nameLabel.heightAnchor.constraint(equalToConstant: 50),
            nameLabel.bottomAnchor.constraint(equalTo: contentView.bottomAnchor, constant: -5),
        ])
    
    }

    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }

    func configure(name: String, imageName: String) {
        nameLabel.text = name
        instrumentImageView.image = UIImage(named: imageName)
    }
}
