//
//  AboutLicenses.swift
//  glance
//
//  About → Licenses: the notices that travel with every copy of the app. The MIT License asks for Glance's copyright
//  and permission notice in all copies, InsightFace licenses its pretrained model for non-commercial research only,
//  and people should know this is an unofficial fork, not Face ID, and comes with no warranty.
//

import SwiftUI

/// One notice in About → Licenses: a row on the page, and its full text in a popup.
enum LicenseNotice: CaseIterable {
    case glance
    case glanceIsland
    case faceModel
    case disclaimer

    /// Who holds the copyright in this fork's own changes. Keep it in step with the second copyright line in LICENSE
    /// and with `INFOPLIST_KEY_NSHumanReadableCopyright` in the Xcode project.
    static let modificationsCopyrightHolder = "alopex1105"

    var title: String {
        switch self {
        case .glance: "Glance"
        case .glanceIsland: "Glance Island changes"
        case .faceModel: "Face recognition model"
        case .disclaimer: "Disclaimer"
        }
    }

    /// The row's subtitle, repeated under the popup's title.
    var summary: String {
        switch self {
        case .glance: "MIT License · © 2026 Jonathan Zhou"
        case .glanceIsland: "MIT License · © 2026 \(Self.modificationsCopyrightHolder)"
        case .faceModel: "InsightFace ArcFace · Non-commercial use only"
        case .disclaimer: "Unofficial · Not Face ID · No warranty"
        }
    }

    var text: String {
        switch self {
        case .glance:
            """
            MIT License

            Copyright (c) 2026 Jonathan Zhou

            \(Self.mitPermissionNotice)
            """
        case .glanceIsland:
            """
            Glance Island is an unofficial, modified version of Glance by Jonathan Zhou. Its changes are released \
            under the same MIT License as Glance, and Glance's own copyright and permission notice is kept in full, \
            as that license requires.

            Source code: github.com/\(UpdaterController.repository)

            MIT License

            Copyright (c) 2026 Jonathan Zhou
            Copyright (c) 2026 \(Self.modificationsCopyrightHolder) (Glance Island modifications)

            \(Self.mitPermissionNotice)
            """
        case .faceModel:
            """
            Glance Island recognizes faces with InsightFace's pretrained ArcFace model (w600k_mbf, from the \
            buffalo_s pack), converted to Core ML and built into the app.

            InsightFace's code is under the MIT License, but its pretrained models are not. InsightFace states: \
            "The training data containing the annotation (and the models trained with these data) are available \
            for non-commercial research purposes only."

            So, for Glance Island:

            • It is free, and must stay non-commercial: it can't be sold, put behind a paywall or ads, or built \
            into a paid product or service.

            • The MIT License covers the code of Glance and Glance Island only. It grants no rights to the model.

            • Anyone who copies, modifies or redistributes Glance Island takes on the model's terms too. Any \
            commercial use needs a license from InsightFace.

            InsightFace: github.com/deepinsight/insightface
            """
        case .disclaimer:
            """
            Unofficial. Glance Island is maintained independently. It is not made, endorsed or supported by \
            Jonathan Zhou, InsightFace or Apple. Please report problems on Glance Island's GitHub Issues, not to them.

            Not Face ID. A Mac camera can't sense depth, so Glance Island can't match Face ID's security. With \
            Heavy liveness detection on, it blocks printed photos and photos on a screen with reasonable \
            confidence, but not reliably a video of you. It unlocks your Mac by typing your saved login password \
            for you, so treat it as a convenience, not as extra security.

            No warranty. Glance Island is provided "as is", without warranty of any kind, as the MIT License sets \
            out. You use it at your own risk.

            Apple, Mac, MacBook Pro, Face ID and Dynamic Island are trademarks of Apple Inc.
            """
        }
    }

    /// The MIT License's terms after its copyright line, word for word as in LICENSE, with the hard line breaks
    /// joined so the text wraps to the popup.
    private static let mitPermissionNotice = """
        Permission is hereby granted, free of charge, to any person obtaining a copy of this software and \
        associated documentation files (the "Software"), to deal in the Software without restriction, including \
        without limitation the rights to use, copy, modify, merge, publish, distribute, sublicense, and/or sell \
        copies of the Software, and to permit persons to whom the Software is furnished to do so, subject to the \
        following conditions:

        The above copyright notice and this permission notice shall be included in all copies or substantial \
        portions of the Software.

        THE SOFTWARE IS PROVIDED "AS IS", WITHOUT WARRANTY OF ANY KIND, EXPRESS OR IMPLIED, INCLUDING BUT NOT \
        LIMITED TO THE WARRANTIES OF MERCHANTABILITY, FITNESS FOR A PARTICULAR PURPOSE AND NONINFRINGEMENT. IN NO \
        EVENT SHALL THE AUTHORS OR COPYRIGHT HOLDERS BE LIABLE FOR ANY CLAIM, DAMAGES OR OTHER LIABILITY, WHETHER \
        IN AN ACTION OF CONTRACT, TORT OR OTHERWISE, ARISING FROM, OUT OF OR IN CONNECTION WITH THE SOFTWARE OR \
        THE USE OR OTHER DEALINGS IN THE SOFTWARE.
        """
}

/// A notice's full text in the Settings popup card: its title and summary, then the text in a scrolling,
/// selectable block so it can be read in full and copied.
struct LicenseNoticePopup: View {
    let notice: LicenseNotice

    /// Tall enough to read the MIT License in a few scrolls, short enough for the card to fit the Settings window.
    private let textHeight: CGFloat = 340

    var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            VStack(alignment: .leading, spacing: 2) {
                Text(notice.title)
                    .font(.system(size: 16, weight: .semibold))
                    .foregroundStyle(SettingsMetrics.textPrimary)
                Text(notice.summary)
                    .font(.system(size: 11))
                    .foregroundStyle(SettingsMetrics.textTertiary)
            }
            // Clear of the card's close button in its top-trailing corner.
            .padding(.trailing, 28)
            .frame(maxWidth: .infinity, alignment: .leading)

            ScrollView(.vertical) {
                Text(notice.text)
                    .font(.system(size: 11))
                    .foregroundStyle(SettingsMetrics.textSecondary)
                    .lineSpacing(2)
                    .textSelection(.enabled)
                    .fixedSize(horizontal: false, vertical: true)
                    .frame(maxWidth: .infinity, alignment: .leading)
            }
            .frame(height: textHeight)
        }
    }
}
