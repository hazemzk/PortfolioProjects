select *
from PortfolioProject..CovidDeaths$
where continent is not NULL
order by 3,4

-- select data that we are going to be using

select location, date, total_cases, new_cases, total_deaths, population
from PortfolioProject..CovidDeaths$
order by 1,2

-- looking at total cases vs Total deaths
-- shows likelihood of dying if you contract in one country
select location, date, total_cases, total_deaths, (total_deaths/total_cases*100) DeathPercentage
from PortfolioProject..CovidDeaths$
where location like '%states%'
and continent is not NULL
order by 1,2

--looking at totalcases vs population
select location, date, population, total_cases, (total_cases/population)*100 InfectedPercentage
from PortfolioProject..CovidDeaths$
where location like '%states%'
and continent is not NULL
order by 1,2


-- looking at countries with highest infection rate compared to population
select location, population, max(total_cases) HIC, max((total_cases/population))*100 InfectedPercentage
from PortfolioProject..CovidDeaths$
--where date  < '2021-04-1 00:00:00.000'
where continent is not NULL
group by location, population
order by InfectedPercentage desc

--let's break things down by countinent


--highest Death Count
select continent, MAX(cast(total_deaths as int)) TotalDeath
from PortfolioProject..CovidDeaths$
--where date  < '2021-04-1 00:00:00.000'
where continent is not NULL
group by date 
order by TotalDeath desc

-- Global Numbers
select  sum(new_cases) totalcases, sum(cast(new_deaths as int)) totaldeath ,sum(cast(new_deaths as int))/sum(new_cases)*100 as deathpersentage
from PortfolioProject..CovidDeaths$
where continent is not null
--group by date
order by deathpersentage desc

-- vaccintions and death
----looking to population vs vaccinations
select dea.continent, dea.location, dea.date, dea.population, vac.new_vaccinations
, sum(Convert(int, vac.new_vaccinations)) over (partition by dea.location order by dea.location,
dea.date) as RollingPeopleVaccinationated
--,(RollingPeopleVaccinationated/population)*100
from PortfolioProject..CovidDeaths$  dea
join portfolioProject..CovidVaccinations  vac
    on dea.location = vac.location and dea.date = vac.date 
where dea.continent is not null
order by 2,3

----Use CTE
with popvsvac(continent, location, date, population, new_vaccinations, RollingPeopleVaccinationated)
as
(
select dea.continent, dea.location, dea.date, dea.population, vac.new_vaccinations
, sum(Convert(int, vac.new_vaccinations)) over (partition by dea.location order by dea.location,
dea.date) as RollingPeopleVaccinationated
--,(RollingPeopleVaccinationated/population)*100
from PortfolioProject..CovidDeaths$  dea
join portfolioProject..CovidVaccinations  vac
    on dea.location = vac.location and dea.date = vac.date 
where dea.continent is not null
--order by 2,3
)

select *, (RollingPeopleVaccinationated/population)*100
from popvsvac


------ Temp table
DROP Table if exists #percentPeopleVaccenated 
CREATE TABLE #percentPeopleVaccenated
(
    continent NVARCHAR(255),
    location  NVARCHAR(255),
    [Date]    DATETIME,
    population NUMERIC(18,0),
    new_vaccinations NUMERIC(18,0),
    RollingPeopleVaccinationated NUMERIC(18,0)
);


INSERT INTO #percentPeopleVaccenated
(
    continent,
    location,
    [Date],
    population,
    new_vaccinations,
    RollingPeopleVaccinationated
)
SELECT
    dea.continent,
    dea.location,
    dea.[date],
    dea.population,
    vac.new_vaccinations,
    SUM(CAST(vac.new_vaccinations AS BIGINT))
        OVER (PARTITION BY dea.location ORDER BY dea.[date]) AS RollingPeopleVaccinationated
FROM PortfolioProject..CovidDeaths$ AS dea
JOIN PortfolioProject..CovidVaccinations AS vac
    ON dea.location = vac.location
   AND dea.[date]   = vac.[date]
WHERE dea.continent IS NOT NULL;

SELECT *,
       (RollingPeopleVaccinationated * 100.0 / NULLIF(population, 0)) AS PercentVaccinated
FROM #percentPeopleVaccenated;

----- creating view to store data for later visualizations
create view PercentPopulationVaccenated as
SELECT
    dea.continent,
    dea.location,
    dea.[date],
    dea.population,
    vac.new_vaccinations,
    SUM(CAST(vac.new_vaccinations AS BIGINT))
        OVER (PARTITION BY dea.location ORDER BY dea.[date]) AS RollingPeopleVaccinationated
FROM PortfolioProject..CovidDeaths$ AS dea
JOIN PortfolioProject..CovidVaccinations AS vac
    ON dea.location = vac.location
   AND dea.[date]   = vac.[date]
WHERE dea.continent IS NOT NULL;

