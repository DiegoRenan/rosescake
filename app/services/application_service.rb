# Base dos service objects: `Foo.call(...)` em vez de `Foo.new(...).call`.
# Cada service devolve o seu próprio resultado (um Data com o que o chamador
# precisa); a convenção completa está em docs/SERVICE_OBJECTS.md.
class ApplicationService
  def self.call(...) = new(...).call
end
