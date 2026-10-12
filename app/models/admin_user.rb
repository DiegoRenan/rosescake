class AdminUser < ApplicationRecord
  # Collaborators / staff. No self-registration and no email confirmation —
  # admin accounts are created via seeds or the admin panel.
  devise :database_authenticatable,
         :recoverable, :rememberable, :validatable

  include ThemePreference
  include FontSizePreference
end
