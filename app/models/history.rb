class History < ApplicationRecord
  # No hard belongs_to associations to preserve loose coupling.
  # If you want to load the user/resource you can do so manually or via optional pseudo-associations:
  belongs_to :user, optional: true
  belongs_to :resource, optional: true

  validates :status, inclusion: { in: %w[Cancelled Utilized Rejected Released] }
end
