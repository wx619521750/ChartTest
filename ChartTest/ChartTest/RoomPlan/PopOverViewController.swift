//
//  PopOverViewController.swift
//  ChartTest
//
//  Simple title-list popover used by the RoomPlan editor.
//

import UIKit

/// Receives the zero-based index of the selected popover item.
protocol PopOverViewControllerDelegate: AnyObject {
    func popOverController(selectIndex: Int)
}

/// Presents a list of actions anchored to a RoomPlan canvas location.
final class PopOverViewController: UIViewController, UIPopoverPresentationControllerDelegate {
    /// Titles displayed in the action list.
    var titles: [String]
    /// Identifies the action group for the presenting view.
    var tag: Int = 0
    /// Receives selection callbacks from the table view.
    weak var delegate: PopOverViewControllerDelegate?

    private let preferredSize: CGSize
    private weak var sourceView: UIView?
    private let tableView = UITableView(frame: .zero, style: .plain)

    /// Creates a popover with the supplied titles and presentation size.
    init(titles: [String], size: CGSize, sourceView: UIView) {
        self.titles = titles
        self.preferredSize = size
        self.sourceView = sourceView
        super.init(nibName: nil, bundle: nil)

        modalPresentationStyle = .popover
        preferredContentSize = size
        popoverPresentationController?.sourceView = sourceView
        popoverPresentationController?.sourceRect = sourceView.bounds
        popoverPresentationController?.permittedArrowDirections = [.up, .down, .left, .right]
        popoverPresentationController?.delegate = self
    }

    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }

    override func viewDidLoad() {
        super.viewDidLoad()
        view.backgroundColor = .systemBackground
        configureTableView()
    }

    override func viewDidLayoutSubviews() {
        super.viewDidLayoutSubviews()
        tableView.frame = view.bounds
    }

    private func configureTableView() {
        tableView.frame = view.bounds
        tableView.autoresizingMask = [.flexibleWidth, .flexibleHeight]
        tableView.backgroundColor = .clear
        tableView.rowHeight = titles.isEmpty
            ? 44
            : max(1, preferredSize.height / CGFloat(titles.count))
        tableView.separatorInset = .zero
        tableView.dataSource = self
        tableView.delegate = self
        tableView.register(UITableViewCell.self, forCellReuseIdentifier: "PopOverCell")
        view.addSubview(tableView)
    }
}

// MARK: - UIPopoverPresentationControllerDelegate
extension PopOverViewController {
    /// 禁止 iPhone 将 popover 自适应成底部 sheet，保持小型浮层样式。
    func adaptivePresentationStyle(
        for controller: UIPresentationController
    ) -> UIModalPresentationStyle {
        .none
    }

    /// 在横竖屏或尺寸类别变化时仍保持 popover 样式。
    func adaptivePresentationStyle(
        for controller: UIPresentationController,
        traitCollection: UITraitCollection
    ) -> UIModalPresentationStyle {
        .none
    }
}

extension PopOverViewController: UITableViewDataSource, UITableViewDelegate {
    func tableView(_ tableView: UITableView, numberOfRowsInSection section: Int) -> Int {
        titles.count
    }

    func tableView(
        _ tableView: UITableView,
        cellForRowAt indexPath: IndexPath
    ) -> UITableViewCell {
        let cell = tableView.dequeueReusableCell(
            withIdentifier: "PopOverCell",
            for: indexPath
        )
        var content = cell.defaultContentConfiguration()
        content.text = titles[indexPath.row]
        content.textProperties.alignment = .center
        content.textProperties.font = .systemFont(ofSize: 15)
        cell.contentConfiguration = content
        cell.selectionStyle = .default
        return cell
    }

    func tableView(_ tableView: UITableView, didSelectRowAt indexPath: IndexPath) {
        tableView.deselectRow(at: indexPath, animated: true)
        delegate?.popOverController(selectIndex: indexPath.row)
    }
}
