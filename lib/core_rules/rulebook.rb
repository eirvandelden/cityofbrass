module CoreRules
  class Rulebook < Struct.new(
    :slug,          #: String?
    :name,          #: String?
    :active,        #: String?
    :stock,         #: String?
    :d20_system,    #: String?
    :default_dice,  #: String?
    :license,       #: Hash[String, String]?
    keyword_init: true
  )
    #: () -> bool
    def active? = active == "true"

    #: () -> bool
    def stock?  = stock  == "true"

    #: () -> bool
    def d20_system? = d20_system == "true"
  end
end
