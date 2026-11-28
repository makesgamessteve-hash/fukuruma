-- A thread of the dolls' life (story-threads spec): "The Seed Vault". Once the Commander has found two species, the ship
-- AI suggests keeping their seeds; the first harvest in a biotope after that starts the vault, and from then on the
-- biotopes' crops ripen faster (living.lua reads the vault).
return {
  id = "the_seed_vault",
  name = "THE SEED VAULT",
  steps = {
    { id = "idea", text = "WE HAVE FOUND LIFE. HARVEST A BIOTOPE, AND WE CAN START A SEED VAULT.",
      when = function()
        local n = 0
        for _ in pairs(require("survival").state().found.species) do n = n + 1 end
        return n >= 2
      end,
      on = function(ctx) ctx.state.food = require("economy").state().items.food or 0 end },
    { id = "vault", text = "THE SEED VAULT IS STARTED. THE BIOTOPES' CROPS WILL RIPEN FASTER.",
      when = function(ctx) return (require("economy").state().items.food or 0) > ctx.state.food end,
      on = function() require("living").state().vault = true end },
  },
}
