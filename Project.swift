import ProjectDescription

let project = Project(
    name: "PerfumeSoul",
    organizationName: "afon.com",
    targets: [
        Target.target(
            name: "PerfumeSoul",
            destinations: .iOS,
            product: .app,
            bundleId: "afon-com.PerfumeSoul",
            deploymentTargets: .iOS("18.0"),
            infoPlist: .file(path: "PerfumeSoul/Info.plist"),
            sources: .sourceFilesList(globs: ["PerfumeSoul/**/*.swift"]),
            resources: [
                "PerfumeSoul/Resources/Assets.xcassets",
                "PerfumeSoul/Resources/Base.lproj/**",
                "PerfumeSoul/Classes/Core/CoreData/**/*.xcdatamodeld",
                "PerfumeSoul/Resources/en.lproj/**",
                "PerfumeSoul/Resources/ru.lproj/**"
            ],
            dependencies: [],
            settings: .settings(
                base: [
                    "ASSETCATALOG_COMPILER_GENERATE_ASSET_SYMBOLS": "YES",
                    "ASSETCATALOG_COMPILER_GENERATE_SWIFT_ASSET_SYMBOL_EXTENSIONS": "YES",
                    "MARKETING_VERSION": "1.0",
                    "CURRENT_PROJECT_VERSION": "1"
                ]
            )
        ),
        Target.target(
            name: "PerfumeSoulTests",
            destinations: .iOS,
            product: .unitTests,
            bundleId: "afon-com.PerfumeSoulTests",
            deploymentTargets: .iOS("18.0"),
            infoPlist: .default,
            sources: .sourceFilesList(globs: ["PerfumeSoulTests/**/*.swift"]),
            resources: [],
            dependencies: [
                .target(name: "PerfumeSoul")
            ]
        ),
        Target.target(
            name: "PerfumeSoulUITests",
            destinations: .iOS,
            product: .uiTests,
            bundleId: "afon-com.PerfumeSoulUITests",
            deploymentTargets: .iOS("18.0"),
            infoPlist: .default,
            sources: .sourceFilesList(globs: ["PerfumeSoulUITests/**/*.swift"]),
            resources: [],
            dependencies: [
                .target(name: "PerfumeSoul")
            ]
        )
    ],
    schemes: [
        .scheme(
            name: "PerfumeSoulTests",
            shared: true,
            buildAction: .buildAction(targets: ["PerfumeSoul", "PerfumeSoulTests"]),
            testAction: .targets(["PerfumeSoulTests"], configuration: .debug)
        ),
        .scheme(
            name: "PerfumeSoul-Local",
            shared: true,
            buildAction: .buildAction(targets: ["PerfumeSoul"]),
            runAction: .runAction(
                configuration: .debug,
                executable: "PerfumeSoul",
                arguments: .arguments(environmentVariables: [
                    "PERFUME_SOUL_BACKEND_URL": "http://127.0.0.1:8080"
                ])
            )
        )
    ]
)
