class Message < ApplicationRecord
  has_rich_text :body

  scope :read, -> { where read_at: nil }
  scope :short, -> { select("id, sender_id, recipient_id, sender_deleted, recipient_deleted, subject, read_at, created_at") }

  belongs_to :sender,
    class_name: "Resident",
    foreign_key: "sender_id"
  belongs_to :recipient,
    class_name: "Resident",
    foreign_key: "recipient_id"

  has_one :sender_user,
          -> { select("users.id, email, status").where(status: User::ACTIVE_STATUS) },
          through: :sender,
          source: :user,
          class_name: "User"

  validates :sender_id, presence: true
  validates :recipient_id, presence: true
  validates :subject, presence: true, length: { maximum: 255 }
  #: (untyped) -> untyped
  def self.search(search)
    query = "%#{sanitize_sql_like(search.to_s)}%"

    left_joins(:rich_text_body)
      .where("messages.subject LIKE :query ESCAPE '\\' OR action_text_rich_texts.body LIKE :query ESCAPE '\\'", query: query)
  end

  # marks a message as deleted by either the sender or the recepient, which ever the user that was passed is.
  # When both sender and recepient marks it deleted, it is destroyed.
  #: (untyped) -> untyped
  def mark_message_deleted(resident_id)
    self.sender_deleted = true if self.sender_id == resident_id
    self.recipient_deleted = true if self.recipient_id == resident_id
    self.sender_deleted && self.recipient_deleted ? self.destroy : save!
  end

  # Read message and if it is read by recepient then mark it is read
  #: (untyped) -> untyped
  def readingmessage(reader)
    if !self.read? && self.recipient.id==reader
      self.read_at = Time.now
      self.save!
    end
  end

  # Based on if a message has been read by it's recepient returns true or false.
  #: () -> untyped
  def read?
    self.read_at.nil? ? false : true
  end

  #: (untyped) -> untyped
  def can_auth(user)
    return false if user.nil?
    return true if user == sender.user
    return true if user == recipient.user
    false
  end
end
