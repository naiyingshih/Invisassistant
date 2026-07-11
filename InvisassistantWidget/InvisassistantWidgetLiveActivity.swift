//
//  InvisassistantWidgetLiveActivity.swift
//  InvisassistantWidget
//
//  Created by NY on 2026/7/5.
//

import ActivityKit
import WidgetKit
import SwiftUI

struct InvisassistantWidgetAttributes: ActivityAttributes {
    public struct ContentState: Codable, Hashable {
        // Dynamic stateful properties about your activity go here!
        var emoji: String
    }

    // Fixed non-changing properties about your activity go here!
    var name: String
}

struct InvisassistantWidgetLiveActivity: Widget {
    var body: some WidgetConfiguration {
        ActivityConfiguration(for: InvisassistantWidgetAttributes.self) { context in
            // Lock screen/banner UI goes here
            VStack {
                Text("Hello \(context.state.emoji)")
            }
            .activityBackgroundTint(Color.cyan)
            .activitySystemActionForegroundColor(Color.black)

        } dynamicIsland: { context in
            DynamicIsland {
                // Expanded UI goes here.  Compose the expanded UI through
                // various regions, like leading/trailing/center/bottom
                DynamicIslandExpandedRegion(.leading) {
                    Text("Leading")
                }
                DynamicIslandExpandedRegion(.trailing) {
                    Text("Trailing")
                }
                DynamicIslandExpandedRegion(.bottom) {
                    Text("Bottom \(context.state.emoji)")
                    // more content
                }
            } compactLeading: {
                Text("L")
            } compactTrailing: {
                Text("T \(context.state.emoji)")
            } minimal: {
                Text(context.state.emoji)
            }
            .widgetURL(URL(string: "http://www.apple.com"))
            .keylineTint(Color.red)
        }
    }
}

extension InvisassistantWidgetAttributes {
    fileprivate static var preview: InvisassistantWidgetAttributes {
        InvisassistantWidgetAttributes(name: "World")
    }
}

extension InvisassistantWidgetAttributes.ContentState {
    fileprivate static var smiley: InvisassistantWidgetAttributes.ContentState {
        InvisassistantWidgetAttributes.ContentState(emoji: "😀")
     }
     
     fileprivate static var starEyes: InvisassistantWidgetAttributes.ContentState {
         InvisassistantWidgetAttributes.ContentState(emoji: "🤩")
     }
}

#Preview("Notification", as: .content, using: InvisassistantWidgetAttributes.preview) {
   InvisassistantWidgetLiveActivity()
} contentStates: {
    InvisassistantWidgetAttributes.ContentState.smiley
    InvisassistantWidgetAttributes.ContentState.starEyes
}
