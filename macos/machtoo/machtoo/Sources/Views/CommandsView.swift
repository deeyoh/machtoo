//
//  CommandsView.swift
//  machtoo
//
//  Created by Ryan Dioneda on 11/18/26.
//

import Foundation
import SwiftUI

struct CommandsView: View {
    @State private var viewModel: ViewModel
    @State private var search = ""
    @State private var selection: Command.ID?
    @FocusState private var isSearchFocused: Bool

    init(manager: CommandsManager) {
        let viewModel = ViewModel(manager: manager)
        _viewModel = State(initialValue: viewModel)
        _selection = State(initialValue: viewModel.commands.first?.id)
    }
    
    private var filteredCommands: [Command] {
        let query = search.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !query.isEmpty else { return viewModel.commands }
        
        return viewModel.commands.filter {
            $0.name.localizedCaseInsensitiveContains(query)
            || $0.description.localizedCaseInsensitiveContains(query)
            || $0.id.localizedCaseInsensitiveContains(query)
        }
    }
    
    private var selectedCommand: Command? {
        filteredCommands.first { $0.id == selection }
    }

    var body: some View {
        VStack(spacing: 0) {
            CommandSearchField(
                search: $search,
                isFocused: $isSearchFocused
            )

            Divider()

            HSplitView {
                CommandsList(
                    commands: filteredCommands,
                    selection: $selection
                )
                .frame(minWidth: 160, idealWidth: 220, maxWidth: 280)

                CommandMarkdown(command: selectedCommand)
                    .frame(
                        minWidth: 300,
                        maxWidth: .infinity,
                        maxHeight: .infinity
                    )
            }
        }
        .frame(minWidth: 600, minHeight: 400)
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background {
            RoundedRectangle(cornerRadius: 28)
                .fill(.ultraThinMaterial)
                .gesture(WindowDragGesture())
        }
        .task {
            isSearchFocused = true
        }
        .onChange(of: filteredCommands.map(\.id)) {
            if selectedCommand == nil {
                selection = filteredCommands.first?.id
            }
        }
    }
}

private struct CommandSearchField: View {
    @Binding var search: String
    @FocusState.Binding var isFocused: Bool

    var body: some View {
        HStack(spacing: 12) {
            Image(systemName: "magnifyingglass")
                .foregroundStyle(.secondary)

            TextField("Search commands...", text: $search)
                .textFieldStyle(.plain)
                .font(.system(size: 16))
                .focused($isFocused)
        }
        .padding(16)
    }
}

private struct CommandMarkdown: View {
    let command: Command?
    
    var body: some View {
        Group {
            if let command {
                VStack(spacing: 8) {
                    Text(command.name)
                        .font(.headline)
                    Text("Markdown preview placeholder")
                }
            } else {
                Text("No command selected")
                    .font(.headline)
            }
        }
    }
}

private struct CommandsList: View {
    let commands: [Command]
    
    @Binding var selection: Command.ID?
    
    var body: some View {
        List(selection: $selection) {
            ForEach(commands) { command in
                CommandRow(command: command)
                    .tag(command.id)
                    .listRowInsets(EdgeInsets(
                        top:2,
                        leading: 6,
                        bottom: 2,
                        trailing: 6
                    ))
                    .listRowSeparator(.hidden)
            }
        }
        .listStyle(.plain)
        .scrollContentBackground(.hidden)
    }
}

private struct CommandRow: View {
    let command: Command
    
    var body: some View {
        HStack {
            VStack(alignment: .leading, spacing: 4) {
                Text(command.name)
                    .font(.system(size: 14, weight: .medium))
                    .lineLimit(1)

                Text(command.description)
                    .font(.system(size: 12))
                    .foregroundStyle(CoreStyles.Colors.primaryFg)
                    .lineLimit(1)
            }

            Spacer(minLength: 0)
        }
        .padding(.vertical, 8)
        .frame(maxWidth: .infinity, alignment: .leading)
        .contentShape(Rectangle())
    }
}
