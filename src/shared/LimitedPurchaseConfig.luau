--!strict
-- Limited Exclusive direct-purchase catalog.
-- Product IDs and Robux prices intentionally remain disabled until approved values are supplied.
local LimitedPurchaseConfig = {}

LimitedPurchaseConfig.Products = {
	{ AnimalId = "MoonlitKitsune", Tier = 1, ProductId = 0, PriceRobux = 0, Enabled = false },
	{ AnimalId = "CrystalGriffin", Tier = 2, ProductId = 0, PriceRobux = 0, Enabled = false },
	{ AnimalId = "CelestialPhoenix", Tier = 3, ProductId = 0, PriceRobux = 0, Enabled = false },
	{ AnimalId = "AstralLeviathan", Tier = 4, ProductId = 0, PriceRobux = 0, Enabled = false },
	{ AnimalId = "EternalDragon", Tier = 5, ProductId = 0, PriceRobux = 0, Enabled = false },
	{ AnimalId = "VoidSeraph", Tier = 6, ProductId = 0, PriceRobux = 0, Enabled = false },
}

function LimitedPurchaseConfig.GetByAnimalId(animalId: string)
	for _, product in ipairs(LimitedPurchaseConfig.Products) do
		if product.AnimalId == animalId then
			return product
		end
	end
	return nil
end

function LimitedPurchaseConfig.GetByProductId(productId: number)
	if productId <= 0 then return nil end
	for _, product in ipairs(LimitedPurchaseConfig.Products) do
		if product.Enabled and product.ProductId == productId then
			return product
		end
	end
	return nil
end

return LimitedPurchaseConfig
