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
    #: () -> untyped
    def active? = active == "true"
    #: () -> untyped
    def stock?  = stock  == "true"
    #: () -> untyped
    def d20_system? = d20_system == "true"
  end
end
