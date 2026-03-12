import SwiftUI

struct AvatarView: View {
    let initials: String
    var size: CGFloat = 60

    var body: some View {
        ZStack {
            Circle()
                .fill(Color.appAccent.gradient)
                .frame(width: size, height: size)

            Text(initials)
                .font(.system(size: size * 0.35, weight: .semibold))
                .foregroundStyle(.white)
        }
    }
}
