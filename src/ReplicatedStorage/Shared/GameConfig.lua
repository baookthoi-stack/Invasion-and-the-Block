--!strict
local GameConfig = {
    MAX_DAYS = 99,
    DAY_SECONDS = 45,
    NIGHT_SECONDS = 35,
    CAMPFIRE_START = 100,
    CAMPFIRE_MAX = 100,
    CAMPFIRE_DRAIN_PER_SEC_NIGHT = 0.75,
    WOOD_FUEL_AMOUNT = 22,
    WALL_COST_WOOD = 4,
    FOOD_HEAL = 35,
    Recipes = {
        { Id = "stone_sword", Name = "Kiếm Đá", CostWood = 2, CostStone = 4, CostIron = 0, Damage = 26, Kind = "Sword" },
        { Id = "iron_sword", Name = "Kiếm Sắt", CostWood = 2, CostStone = 0, CostIron = 4, Damage = 42, Kind = "Sword" },
        { Id = "iron_axe", Name = "Rìu Sắt", CostWood = 2, CostStone = 2, CostIron = 3, GatherBonus = 2, Kind = "Axe" },
        { Id = "bread", Name = "Bánh mì (+1)", CostWood = 2, CostStone = 0, CostIron = 0, Food = 1, Kind = "Food" },
    },
}
return GameConfig
