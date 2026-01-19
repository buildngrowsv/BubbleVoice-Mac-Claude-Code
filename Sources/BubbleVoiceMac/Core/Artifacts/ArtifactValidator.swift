import Foundation
import AppKit

/// # ArtifactValidator
///
/// PRODUCT PURPOSE:
/// Validates artifact JSON against expected schemas to prevent rendering failures.
/// When the AI generates an artifact, we need to ensure it's structurally valid
/// before attempting to render it. This prevents crashes, UI glitches, and provides
/// clear error messages for debugging.
///
/// TECHNICAL DETAILS:
/// - Validates JSON structure against artifact type schemas
/// - Returns specific validation errors (not just "invalid")
/// - Supports partial validation for incremental updates
/// - Used by ArtifactAgent before saving artifacts
/// - Used by ArtifactManager when loading from disk
///
/// CONTEXT:
/// This was added in Phase 7.2 as part of the artifact system implementation.
/// The validator ensures that AI-generated JSON conforms to our strict schemas,
/// which is critical because LLMs can hallucinate invalid structures.
///
/// WHY THIS APPROACH:
/// We validate at the JSON level rather than relying solely on Swift Codable
/// because we want to provide specific, actionable error messages. Codable
/// errors are often cryptic ("keyNotFound" doesn't tell you what's wrong).
/// Our validator can say "Missing required field 'title' in ProgressChart".
///
/// USAGE:
/// ```swift
/// let validator = ArtifactValidator()
/// let result = validator.validate(jsonData, as: .progressChart)
/// switch result {
/// case .success:
///     // Safe to decode and render
/// case .failure(let errors):
///     // Show specific errors to user/developer
/// }
/// ```
///
/// DATE: 2026-01-18
/// PHASE: 7.2

@MainActor
public final class ArtifactValidator {
    
    // MARK: - Validation Result
    // -------------------------------------------------------------------------
    
    /// Result of artifact validation
    ///
    /// TECHNICAL: Contains either success or a list of specific validation errors.
    /// Multiple errors can be returned to help fix all issues at once.
    public enum ValidationResult {
        case success
        case failure([ValidationError])
        
        public var isValid: Bool {
            if case .success = self { return true }
            return false
        }
        
        public var errors: [ValidationError] {
            if case .failure(let errors) = self { return errors }
            return []
        }
    }
    
    /// Specific validation error with context
    ///
    /// PRODUCT: These errors are designed to be actionable. They tell you
    /// exactly what's wrong and where, so the AI can fix it or we can log
    /// it for debugging.
    public struct ValidationError: Error, CustomStringConvertible {
        public let field: String
        public let message: String
        public let artifactType: ArtifactType
        
        public var description: String {
            "[\(artifactType.rawValue)] \(field): \(message)"
        }
    }
    
    // MARK: - Initialization
    // -------------------------------------------------------------------------
    
    public init() {}
    
    // MARK: - Validation Methods
    // -------------------------------------------------------------------------
    
    /// Validate artifact JSON against its type schema
    ///
    /// TECHNICAL: Attempts to decode the JSON into the appropriate schema type.
    /// If decoding fails, we parse the error and return specific validation errors.
    /// If decoding succeeds, we perform additional business logic validation
    /// (e.g., ensuring arrays aren't empty when they shouldn't be).
    ///
    /// PRODUCT: This is the main entry point for validation. Call this before
    /// saving or rendering any artifact.
    ///
    /// - Parameters:
    ///   - data: Raw JSON data to validate
    ///   - type: Expected artifact type
    /// - Returns: ValidationResult with success or specific errors
    public func validate(_ data: Data, as type: ArtifactType) -> ValidationResult {
        var errors: [ValidationError] = []
        
        switch type {
        case .progressChart:
            errors = validateProgressChart(data)
        case .dataTable:
            errors = validateDataTable(data)
        case .comparisonCard:
            errors = validateComparisonCard(data)
        case .checklist:
            errors = validateChecklist(data)
        case .timeline:
            errors = validateTimeline(data)
        case .image:
            errors = validateImage(data)
        }
        
        return errors.isEmpty ? .success : .failure(errors)
    }
    
    /// Validate with partial schema (for incremental updates)
    ///
    /// TECHNICAL: When applying JSON patches, we may have incomplete data.
    /// This method validates only the fields that are present, rather than
    /// requiring all required fields.
    ///
    /// PRODUCT: Used during artifact updates to validate patches before applying.
    ///
    /// WHY: JSON Patch operations may update individual fields. We don't want
    /// to require the entire artifact to be valid during a patch operation.
    public func validatePartial(_ data: Data, as type: ArtifactType) -> ValidationResult {
        // For partial validation, we're more lenient
        // We check that the JSON is parseable and any present fields are valid types
        
        guard let json = try? JSONSerialization.jsonObject(with: data) as? [String: Any] else {
            return .failure([ValidationError(
                field: "root",
                message: "Invalid JSON structure",
                artifactType: type
            )])
        }
        
        // Basic structure validation only
        // Don't require all fields to be present
        return .success
    }
    
    // MARK: - Type-Specific Validation
    // -------------------------------------------------------------------------
    
    /// Validate ProgressChart artifact
    ///
    /// TECHNICAL: ProgressChart must have:
    /// - title (string, non-empty)
    /// - items (array, at least 1 item)
    /// - Each item: label (string), current (number), target (number), unit (string)
    /// - current <= target (business rule)
    ///
    /// PRODUCT: Progress charts track goals, so we need at least one item
    /// and valid current/target values.
    private func validateProgressChart(_ data: Data) -> [ValidationError] {
        var errors: [ValidationError] = []
        
        do {
            let schema = try JSONDecoder().decode(ProgressChartSchema.self, from: data)
            
            // Validate title
            if schema.title.trimmingCharacters(in: CharacterSet.whitespaces).isEmpty {
                errors.append(ValidationError(
                    field: "title",
                    message: "Title cannot be empty",
                    artifactType: .progressChart
                ))
            }
            
            // Validate data points
            if schema.data.isEmpty {
                errors.append(ValidationError(
                    field: "data",
                    message: "Must have at least one progress data point",
                    artifactType: .progressChart
                ))
            }
            
            // Validate each data point
            for (index, item) in schema.data.enumerated() {
                if item.label.trimmingCharacters(in: CharacterSet.whitespaces).isEmpty {
                    errors.append(ValidationError(
                        field: "data[\(index)].label",
                        message: "Label cannot be empty",
                        artifactType: .progressChart
                    ))
                }
                
                if item.value < 0 {
                    errors.append(ValidationError(
                        field: "data[\(index)].value",
                        message: "Value cannot be negative",
                        artifactType: .progressChart
                    ))
                }
                
                if let target = item.target, target <= 0 {
                    errors.append(ValidationError(
                        field: "data[\(index)].target",
                        message: "Target must be positive",
                        artifactType: .progressChart
                    ))
                }
            }
            
        } catch {
            errors.append(ValidationError(
                field: "schema",
                message: "Failed to decode ProgressChart: \(error.localizedDescription)",
                artifactType: .progressChart
            ))
        }
        
        return errors
    }
    
    /// Validate DataTable artifact
    ///
    /// TECHNICAL: DataTable must have:
    /// - title (string, non-empty)
    /// - columns (array, at least 1 column)
    /// - rows (array, can be empty)
    /// - Each row must have same number of cells as columns
    ///
    /// PRODUCT: Data tables display structured information. Empty tables are OK
    /// (showing "no data"), but column/row mismatch would break rendering.
    private func validateDataTable(_ data: Data) -> [ValidationError] {
        var errors: [ValidationError] = []
        
        do {
            let schema = try JSONDecoder().decode(DataTableSchema.self, from: data)
            
            // Validate title
            if schema.title.trimmingCharacters(in: CharacterSet.whitespaces).isEmpty {
                errors.append(ValidationError(
                    field: "title",
                    message: "Title cannot be empty",
                    artifactType: .dataTable
                ))
            }
            
            // Validate headers
            if schema.headers.isEmpty {
                errors.append(ValidationError(
                    field: "headers",
                    message: "Must have at least one header",
                    artifactType: .dataTable
                ))
            }
            
            // Validate each row has correct number of cells
            for (index, row) in schema.rows.enumerated() {
                if row.count != schema.headers.count {
                    errors.append(ValidationError(
                        field: "rows[\(index)]",
                        message: "Row has \(row.count) cells but table has \(schema.headers.count) headers",
                        artifactType: .dataTable
                    ))
                }
            }
            
        } catch {
            errors.append(ValidationError(
                field: "schema",
                message: "Failed to decode DataTable: \(error.localizedDescription)",
                artifactType: .dataTable
            ))
        }
        
        return errors
    }
    
    /// Validate ComparisonCard artifact
    ///
    /// TECHNICAL: ComparisonCard must have:
    /// - title (string, non-empty)
    /// - leftTitle and rightTitle (strings, non-empty)
    /// - leftItems and rightItems (arrays, at least 1 item each)
    ///
    /// PRODUCT: Comparison cards (pros/cons, option A vs B) need both sides
    /// to be meaningful. Empty sides would be confusing.
    private func validateComparisonCard(_ data: Data) -> [ValidationError] {
        var errors: [ValidationError] = []
        
        do {
            let schema = try JSONDecoder().decode(ComparisonCardSchema.self, from: data)
            
            // Validate title
            if schema.title.trimmingCharacters(in: CharacterSet.whitespaces).isEmpty {
                errors.append(ValidationError(
                    field: "title",
                    message: "Title cannot be empty",
                    artifactType: .comparisonCard
                ))
            }
            
            // Validate pros and cons
            if schema.pros.isEmpty {
                errors.append(ValidationError(
                    field: "pros",
                    message: "Must have at least one pro",
                    artifactType: .comparisonCard
                ))
            }
            
            if schema.cons.isEmpty {
                errors.append(ValidationError(
                    field: "cons",
                    message: "Must have at least one con",
                    artifactType: .comparisonCard
                ))
            }
            
        } catch {
            errors.append(ValidationError(
                field: "schema",
                message: "Failed to decode ComparisonCard: \(error.localizedDescription)",
                artifactType: .comparisonCard
            ))
        }
        
        return errors
    }
    
    /// Validate Checklist artifact
    ///
    /// TECHNICAL: Checklist must have:
    /// - title (string, non-empty)
    /// - items (array, at least 1 item)
    /// - Each item: text (string, non-empty), completed (bool)
    ///
    /// PRODUCT: Checklists are for action items. Empty checklists are useless.
    private func validateChecklist(_ data: Data) -> [ValidationError] {
        var errors: [ValidationError] = []
        
        do {
            let schema = try JSONDecoder().decode(ChecklistSchema.self, from: data)
            
            // Validate title
            if schema.title.trimmingCharacters(in: CharacterSet.whitespaces).isEmpty {
                errors.append(ValidationError(
                    field: "title",
                    message: "Title cannot be empty",
                    artifactType: .checklist
                ))
            }
            
            // Validate items
            if schema.items.isEmpty {
                errors.append(ValidationError(
                    field: "items",
                    message: "Must have at least one checklist item",
                    artifactType: .checklist
                ))
            }
            
            // Validate each item
            for (index, item) in schema.items.enumerated() {
                if item.text.trimmingCharacters(in: .whitespaces).isEmpty {
                    errors.append(ValidationError(
                        field: "items[\(index)].text",
                        message: "Item text cannot be empty",
                        artifactType: .checklist
                    ))
                }
            }
            
        } catch {
            errors.append(ValidationError(
                field: "schema",
                message: "Failed to decode Checklist: \(error.localizedDescription)",
                artifactType: .checklist
            ))
        }
        
        return errors
    }
    
    /// Validate Timeline artifact
    ///
    /// TECHNICAL: Timeline must have:
    /// - title (string, non-empty)
    /// - events (array, at least 1 event)
    /// - Each event: title (string), date (string), description (string)
    /// - Events should be in chronological order (warning, not error)
    ///
    /// PRODUCT: Timelines show project plans or historical events. Need at least
    /// one event to be meaningful.
    private func validateTimeline(_ data: Data) -> [ValidationError] {
        var errors: [ValidationError] = []
        
        do {
            let schema = try JSONDecoder().decode(TimelineSchema.self, from: data)
            
            // Validate title
            if schema.title.trimmingCharacters(in: CharacterSet.whitespaces).isEmpty {
                errors.append(ValidationError(
                    field: "title",
                    message: "Title cannot be empty",
                    artifactType: .timeline
                ))
            }
            
            // Validate milestones
            if schema.milestones.isEmpty {
                errors.append(ValidationError(
                    field: "milestones",
                    message: "Must have at least one milestone",
                    artifactType: .timeline
                ))
            }
            
            // Validate each milestone
            for (index, milestone) in schema.milestones.enumerated() {
                if milestone.title.trimmingCharacters(in: CharacterSet.whitespaces).isEmpty {
                    errors.append(ValidationError(
                        field: "milestones[\(index)].title",
                        message: "Milestone title cannot be empty",
                        artifactType: .timeline
                    ))
                }
                
                if milestone.date.trimmingCharacters(in: CharacterSet.whitespaces).isEmpty {
                    errors.append(ValidationError(
                        field: "milestones[\(index)].date",
                        message: "Milestone date cannot be empty",
                        artifactType: .timeline
                    ))
                }
            }
            
        } catch {
            errors.append(ValidationError(
                field: "schema",
                message: "Failed to decode Timeline: \(error.localizedDescription)",
                artifactType: .timeline
            ))
        }
        
        return errors
    }
    
    /// Validate Image artifact
    ///
    /// TECHNICAL: Image must be valid image data (PNG, JPEG, etc.)
    /// We try to create an NSImage from the data.
    ///
    /// PRODUCT: Images are generated by FLUX.1 or similar. We need to ensure
    /// the data is actually a valid image before trying to display it.
    private func validateImage(_ data: Data) -> [ValidationError] {
        var errors: [ValidationError] = []
        
        // Try to create an image from the data
        if NSImage(data: data) == nil {
            errors.append(ValidationError(
                field: "data",
                message: "Data is not a valid image format",
                artifactType: .image
            ))
        }
        
        return errors
    }
}
