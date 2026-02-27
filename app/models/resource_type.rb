class ResourceType < ApplicationRecord
  self.inheritance_column = nil # Important: 'type' is a reserved word in Rails for STI

  has_many :resources, dependent: :restrict_with_error
  validates :type, presence: true, uniqueness: true, length: { maximum: 100 }
  validate :validate_schema_definition

  private

  def validate_schema_definition
    return unless schema_definition.present?

    unless schema_definition.is_a?(Hash)
      errors.add(:schema_definition, "must be a valid JSON object")
      return
    end

    if schema_definition.keys.size > 10
      errors.add(:schema_definition, "can have a maximum of 10 properties")
    end

    allowed_types = %w[string number]
    schema_definition.each do |key, value|
      unless allowed_types.include?(value.to_s.downcase)
        errors.add(:schema_definition, "property '#{key}' has invalid type '#{value}'. Allowed types are: string, number")
      end
    end
  end
end
