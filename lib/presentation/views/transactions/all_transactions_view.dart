import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:io_reabo/models/transactionDto.dart';
import 'package:io_reabo/presentation/resources/color_manager.dart';
import 'package:io_reabo/presentation/resources/font_manager.dart';
import 'package:share_plus/share_plus.dart';

class AllTransactionsView extends StatefulWidget {
  final List<TransactionDto> allTransactions;

  const AllTransactionsView({
    super.key,
    required this.allTransactions,
  });

  @override
  State<AllTransactionsView> createState() => _AllTransactionsViewState();
}

class _AllTransactionsViewState extends State<AllTransactionsView> {
  // Variables de filtre
  String _selectedPeriodFilter = 'all';
  String _selectedStatusFilter = 'all';
  String _selectedPackageFilter = 'all';
  String _sortOrder = 'recent'; // recent, oldest, amount_high, amount_low

  // Données filtrées
  List<TransactionDto> _filteredTransactions = [];

  // Contrôleur de recherche
  final TextEditingController _searchController = TextEditingController();

  // Date range pour filtre personnalisé
  DateTimeRange? _customDateRange;

  @override
  void initState() {
    super.initState();
    _filteredTransactions = widget.allTransactions;
    _applyFilters();
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  void _applyFilters() {
    List<TransactionDto> filtered = widget.allTransactions;

    // Filtre par période
    if (_selectedPeriodFilter != 'all') {
      DateTime now = DateTime.now();
      DateTime startDate;

      switch (_selectedPeriodFilter) {
        case 'today':
          startDate = DateTime(now.year, now.month, now.day);
          break;
        case 'week':
          startDate = now.subtract(Duration(days: 7));
          break;
        case 'month':
          startDate = DateTime(now.year, now.month - 1, now.day);
          break;
        case 'custom':
          if (_customDateRange != null) {
            filtered = filtered.where((t) {
              if (t.transactionDate == null) return false;
              return t.transactionDate!.isAfter(_customDateRange!.start) &&
                  t.transactionDate!
                      .isBefore(_customDateRange!.end.add(Duration(days: 1)));
            }).toList();
          }
          startDate = DateTime.now(); // Dummy pour éviter l'erreur
          break;
        default:
          startDate = DateTime(now.year, now.month, now.day);
      }

      if (_selectedPeriodFilter != 'custom') {
        filtered = filtered.where((t) {
          if (t.transactionDate == null) return false;
          return t.transactionDate!.isAfter(startDate);
        }).toList();
      }
    }

    // Filtre par statut
    if (_selectedStatusFilter != 'all') {
      filtered = filtered.where((t) {
        if (t.status == null) return false;
        return t.status!.toLowerCase() == _selectedStatusFilter.toLowerCase();
      }).toList();
    }

    // Filtre par package
    if (_selectedPackageFilter != 'all') {
      filtered = filtered.where((t) {
        if (t.packageId == null) return false;
        return t.packageId!.toLowerCase() ==
            _selectedPackageFilter.toLowerCase();
      }).toList();
    }

    // Filtre par recherche
    if (_searchController.text.isNotEmpty) {
      String searchTerm = _searchController.text.toLowerCase();
      filtered = filtered.where((t) {
        return (t.decoderNumber?.toLowerCase().contains(searchTerm) ?? false) ||
            (t.referenceNumber?.toLowerCase().contains(searchTerm) ?? false) ||
            (t.packageId?.toLowerCase().contains(searchTerm) ?? false);
      }).toList();
    }

    // Tri
    switch (_sortOrder) {
      case 'recent':
        filtered.sort((a, b) {
          if (a.transactionDate == null || b.transactionDate == null) return 0;
          return b.transactionDate!.compareTo(a.transactionDate!);
        });
        break;
      case 'oldest':
        filtered.sort((a, b) {
          if (a.transactionDate == null || b.transactionDate == null) return 0;
          return a.transactionDate!.compareTo(b.transactionDate!);
        });
        break;
      case 'amount_high':
        filtered.sort((a, b) {
          return (b.amountGnf ?? 0).compareTo(a.amountGnf ?? 0);
        });
        break;
      case 'amount_low':
        filtered.sort((a, b) {
          return (a.amountGnf ?? 0).compareTo(b.amountGnf ?? 0);
        });
        break;
    }

    setState(() {
      _filteredTransactions = filtered;
    });
  }

  // Méthode pour obtenir les packages uniques
  List<String> _getUniquePackages() {
    Set<String> packages = {};
    for (var transaction in widget.allTransactions) {
      if (transaction.packageId != null && transaction.packageId!.isNotEmpty) {
        packages.add(transaction.packageId!);
      }
    }
    return packages.toList()..sort();
  }

  String _getRelativeDate(DateTime? date) {
    if (date == null) return 'Date inconnue';

    final now = DateTime.now();
    final difference = now.difference(date);

    if (difference.inDays == 0) {
      if (difference.inHours == 0) {
        if (difference.inMinutes == 0) {
          return 'À l\'instant';
        }
        return 'il y a ${difference.inMinutes} min';
      }
      return 'il y a ${difference.inHours}h';
    } else if (difference.inDays == 1) {
      return 'Hier';
    } else if (difference.inDays < 7) {
      return 'il y a ${difference.inDays} jours';
    } else if (difference.inDays < 30) {
      final weeks = (difference.inDays / 7).floor();
      return 'il y a $weeks semaine${weeks > 1 ? 's' : ''}';
    } else if (difference.inDays < 365) {
      final months = (difference.inDays / 30).floor();
      return 'il y a $months mois';
    } else {
      return DateFormat('dd/MM/yyyy').format(date);
    }
  }

  Map<String, dynamic> _getTransactionDisplay(TransactionDto transaction) {
    String type = 'Réabonnement';
    IconData icon = Icons.refresh_rounded;
    List<Color> gradient = [ColorManager.secondary, ColorManager.mediumBlue];

    if (transaction.amountGnf != null && transaction.amountGnf! < 0) {
      type = 'Paiement';
      icon = Icons.payment_rounded;
      gradient = [ColorManager.error, Colors.pink];
    }

    if (transaction.packageId != null) {
      switch (transaction.packageId!.toLowerCase()) {
        case 'access':
          type = 'ACCESS';
          icon = Icons.lock_open_rounded;
          gradient = [Colors.blue, Colors.lightBlue];
          break;
        case 'evasion':
          type = 'ÉVASION';
          icon = Icons.flight_rounded;
          gradient = [Colors.purple, Colors.deepPurple];
          break;
        case 'essentiel':
          type = 'ESSENTIEL';
          icon = Icons.star_rounded;
          gradient = [Colors.orange, Colors.deepOrange];
          break;
        case 'evasion+':
          type = 'ÉVASION+';
          icon = Icons.flight_takeoff_rounded;
          gradient = [Colors.indigo, Colors.deepPurple];
          break;
        case 'tout+':
          type = 'TOUT+';
          icon = Icons.all_inclusive_rounded;
          gradient = [Colors.teal, Colors.cyan];
          break;
      }
    }

    return {
      'type': type,
      'icon': icon,
      'gradient': gradient,
    };
  }

  Color _getStatusColor(String? status) {
    switch (status?.toLowerCase()) {
      case 'success':
      case 'effectuée':
      case 'completed':
        return Colors.green;
      case 'pending':
      case 'en cours':
        return Colors.orange;
      case 'failed':
      case 'échouée':
        return ColorManager.error;
      default:
        return ColorManager.grey;
    }
  }

  String _getStatusText(String? status) {
    switch (status?.toLowerCase()) {
      case 'success':
      case 'completed':
        return 'Effectuée';
      case 'pending':
        return 'En cours';
      case 'failed':
        return 'Échouée';
      default:
        return status ?? 'Inconnu';
    }
  }

  void _showFilterBottomSheet() {
    // Variables temporaires pour les filtres
    String tempPeriodFilter = _selectedPeriodFilter;
    String tempStatusFilter = _selectedStatusFilter;
    String tempPackageFilter = _selectedPackageFilter;
    DateTimeRange? tempCustomDateRange = _customDateRange;

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) => StatefulBuilder(
        builder: (BuildContext context, StateSetter setModalState) {
          return Container(
            height: MediaQuery.of(context).size.height * 0.8,
            decoration: BoxDecoration(
              color: ColorManager.white,
              borderRadius: const BorderRadius.only(
                topLeft: Radius.circular(24),
                topRight: Radius.circular(24),
              ),
            ),
            child: Column(
              children: [
                // Handle
                Container(
                  margin: const EdgeInsets.symmetric(vertical: 12),
                  height: 4,
                  width: 50,
                  decoration: BoxDecoration(
                    color: ColorManager.grey.withValues(alpha: 0.3),
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),

                // Header
                Padding(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 20, vertical: 8),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        'Filtres',
                        style: TextStyle(
                          fontSize: FontSize.s20,
                          fontWeight: FontWeightManager.bold,
                          color: ColorManager.darkPrimary,
                        ),
                      ),
                      TextButton(
                        onPressed: () {
                          // Réinitialiser les variables temporaires
                          setModalState(() {
                            tempPeriodFilter = 'all';
                            tempStatusFilter = 'all';
                            tempPackageFilter = 'all';
                            tempCustomDateRange = null;
                          });
                          // Réinitialiser les variables principales
                          setState(() {
                            _selectedPeriodFilter = 'all';
                            _selectedStatusFilter = 'all';
                            _selectedPackageFilter = 'all';
                            _customDateRange = null;
                          });
                          _applyFilters();
                          Navigator.pop(context);
                        },
                        child: Text(
                          'Réinitialiser',
                          style: TextStyle(
                            color: ColorManager.error,
                            fontWeight: FontWeightManager.medium,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),

                const Divider(height: 1),

                // Filters content
                Expanded(
                  child: ListView(
                    padding: const EdgeInsets.all(20),
                    children: [
                      // Période
                      _buildFilterSection(
                        title: 'Période',
                        child: Column(
                          children: [
                            _buildRadioTile(
                              title: 'Toutes',
                              value: 'all',
                              groupValue: tempPeriodFilter,
                              onChanged: (value) {
                                setModalState(() {
                                  tempPeriodFilter = value!;
                                  tempCustomDateRange = null;
                                });
                              },
                            ),
                            _buildRadioTile(
                              title: 'Aujourd\'hui',
                              value: 'today',
                              groupValue: tempPeriodFilter,
                              onChanged: (value) {
                                setModalState(() {
                                  tempPeriodFilter = value!;
                                  tempCustomDateRange = null;
                                });
                              },
                            ),
                            _buildRadioTile(
                              title: 'Cette semaine',
                              value: 'week',
                              groupValue: tempPeriodFilter,
                              onChanged: (value) {
                                setModalState(() {
                                  tempPeriodFilter = value!;
                                  tempCustomDateRange = null;
                                });
                              },
                            ),
                            _buildRadioTile(
                              title: 'Ce mois',
                              value: 'month',
                              groupValue: tempPeriodFilter,
                              onChanged: (value) {
                                setModalState(() {
                                  tempPeriodFilter = value!;
                                  tempCustomDateRange = null;
                                });
                              },
                            ),
                            _buildRadioTile(
                              title: 'Personnalisé',
                              value: 'custom',
                              groupValue: tempPeriodFilter,
                              onChanged: (value) async {
                                setModalState(() {
                                  tempPeriodFilter = value!;
                                });

                                final DateTimeRange? result =
                                    await showDateRangePicker(
                                  context: context,
                                  firstDate: DateTime(2020),
                                  lastDate: DateTime.now(),
                                  builder: (context, child) {
                                    return Theme(
                                      data: Theme.of(context).copyWith(
                                        colorScheme: ColorScheme.light(
                                          primary: ColorManager.primary,
                                          onPrimary: ColorManager.white,
                                          surface: ColorManager.white,
                                          onSurface: ColorManager.darkPrimary,
                                        ),
                                      ),
                                      child: child!,
                                    );
                                  },
                                );

                                if (result != null) {
                                  setModalState(() {
                                    tempCustomDateRange = result;
                                  });
                                }
                              },
                            ),
                            if (tempCustomDateRange != null &&
                                tempPeriodFilter == 'custom')
                              Container(
                                margin: const EdgeInsets.only(top: 8, left: 48),
                                padding: const EdgeInsets.symmetric(
                                    horizontal: 12, vertical: 8),
                                decoration: BoxDecoration(
                                  color: ColorManager.lightBlue
                                      .withValues(alpha: 0.3),
                                  borderRadius: BorderRadius.circular(8),
                                ),
                                child: Text(
                                  '${DateFormat('dd/MM/yyyy').format(tempCustomDateRange!.start)} - ${DateFormat('dd/MM/yyyy').format(tempCustomDateRange!.end)}',
                                  style: TextStyle(
                                    fontSize: FontSize.s12,
                                    color: ColorManager.darkPrimary,
                                  ),
                                ),
                              ),
                          ],
                        ),
                      ),

                      const SizedBox(height: 24),

                      // Statut
                      _buildFilterSection(
                        title: 'Statut',
                        child: Column(
                          children: [
                            _buildRadioTile(
                              title: 'Tous',
                              value: 'all',
                              groupValue: tempStatusFilter,
                              onChanged: (value) {
                                setModalState(() {
                                  tempStatusFilter = value!;
                                });
                              },
                            ),
                            _buildRadioTile(
                              title: 'Effectuée',
                              value: 'success',
                              groupValue: tempStatusFilter,
                              onChanged: (value) {
                                setModalState(() {
                                  tempStatusFilter = value!;
                                });
                              },
                            ),
                            _buildRadioTile(
                              title: 'En cours',
                              value: 'pending',
                              groupValue: tempStatusFilter,
                              onChanged: (value) {
                                setModalState(() {
                                  tempStatusFilter = value!;
                                });
                              },
                            ),
                            _buildRadioTile(
                              title: 'Échouée',
                              value: 'failed',
                              groupValue: tempStatusFilter,
                              onChanged: (value) {
                                setModalState(() {
                                  tempStatusFilter = value!;
                                });
                              },
                            ),
                          ],
                        ),
                      ),

                      const SizedBox(height: 24),

                      // Package
                      _buildFilterSection(
                        title: 'Type d\'abonnement',
                        child: Column(
                          children: [
                            _buildRadioTile(
                              title: 'Tous',
                              value: 'all',
                              groupValue: tempPackageFilter,
                              onChanged: (value) {
                                setModalState(() {
                                  tempPackageFilter = value!;
                                });
                              },
                            ),
                            ..._getUniquePackages()
                                .map((package) => _buildRadioTile(
                                      title: package.toUpperCase(),
                                      value: package.toLowerCase(),
                                      groupValue: tempPackageFilter,
                                      onChanged: (value) {
                                        setModalState(() {
                                          tempPackageFilter = value!;
                                        });
                                      },
                                    )),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),

                // Apply button
                Container(
                  padding: const EdgeInsets.all(20),
                  decoration: BoxDecoration(
                    color: ColorManager.white,
                    boxShadow: [
                      BoxShadow(
                        color: ColorManager.black.withValues(alpha: 0.05),
                        blurRadius: 10,
                        offset: const Offset(0, -5),
                      ),
                    ],
                  ),
                  child: SizedBox(
                    width: double.infinity,
                    child: ElevatedButton(
                      onPressed: () {
                        // Appliquer les filtres temporaires aux variables d'état principales
                        setState(() {
                          _selectedPeriodFilter = tempPeriodFilter;
                          _selectedStatusFilter = tempStatusFilter;
                          _selectedPackageFilter = tempPackageFilter;
                          _customDateRange = tempCustomDateRange;
                        });
                        _applyFilters();
                        Navigator.pop(context);
                      },
                      style: ElevatedButton.styleFrom(
                        backgroundColor: ColorManager.primary,
                        padding: const EdgeInsets.symmetric(vertical: 16),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                      ),
                      child: Text(
                        'Appliquer les filtres',
                        style: TextStyle(
                          fontSize: FontSize.s16,
                          fontWeight: FontWeightManager.semiBold,
                          color: ColorManager.white,
                        ),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          );
        },
      ),
    );
  }

  Widget _buildFilterSection({required String title, required Widget child}) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          title,
          style: TextStyle(
            fontSize: FontSize.s16,
            fontWeight: FontWeightManager.bold,
            color: ColorManager.darkPrimary,
          ),
        ),
        const SizedBox(height: 12),
        child,
      ],
    );
  }

  Widget _buildRadioTile({
    required String title,
    required String value,
    required String groupValue,
    required ValueChanged<String?> onChanged,
  }) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: () => onChanged(value),
        borderRadius: BorderRadius.circular(8),
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 8),
          child: Row(
            children: [
              Radio<String>(
                value: value,
                groupValue: groupValue,
                onChanged: onChanged,
                activeColor: ColorManager.primary,
                materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  title,
                  style: TextStyle(
                    fontSize: FontSize.s14,
                    color: ColorManager.darkGrey,
                    fontWeight: value == groupValue
                        ? FontWeightManager.semiBold
                        : FontWeightManager.regular,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  void _showSortBottomSheet() {
    // Variable temporaire pour l'ordre de tri
    String tempSortOrder = _sortOrder;

    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      builder: (context) => StatefulBuilder(
        builder: (BuildContext context, StateSetter setModalState) {
          return Container(
            decoration: BoxDecoration(
              color: ColorManager.white,
              borderRadius: const BorderRadius.only(
                topLeft: Radius.circular(24),
                topRight: Radius.circular(24),
              ),
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  margin: const EdgeInsets.symmetric(vertical: 12),
                  height: 4,
                  width: 50,
                  decoration: BoxDecoration(
                    color: ColorManager.grey.withValues(alpha: 0.3),
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.all(20),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Trier par',
                        style: TextStyle(
                          fontSize: FontSize.s18,
                          fontWeight: FontWeightManager.bold,
                          color: ColorManager.darkPrimary,
                        ),
                      ),
                      const SizedBox(height: 20),
                      _buildSortOption(
                        title: 'Plus récent',
                        value: 'recent',
                        icon: Icons.schedule,
                        isSelected: tempSortOrder == 'recent',
                        onTap: () {
                          setModalState(() {
                            tempSortOrder = 'recent';
                          });
                          setState(() {
                            _sortOrder = 'recent';
                          });
                          _applyFilters();
                          Navigator.pop(context);
                        },
                      ),
                      _buildSortOption(
                        title: 'Plus ancien',
                        value: 'oldest',
                        icon: Icons.history,
                        isSelected: tempSortOrder == 'oldest',
                        onTap: () {
                          setModalState(() {
                            tempSortOrder = 'oldest';
                          });
                          setState(() {
                            _sortOrder = 'oldest';
                          });
                          _applyFilters();
                          Navigator.pop(context);
                        },
                      ),
                      _buildSortOption(
                        title: 'Montant (élevé à faible)',
                        value: 'amount_high',
                        icon: Icons.arrow_downward,
                        isSelected: tempSortOrder == 'amount_high',
                        onTap: () {
                          setModalState(() {
                            tempSortOrder = 'amount_high';
                          });
                          setState(() {
                            _sortOrder = 'amount_high';
                          });
                          _applyFilters();
                          Navigator.pop(context);
                        },
                      ),
                      _buildSortOption(
                        title: 'Montant (faible à élevé)',
                        value: 'amount_low',
                        icon: Icons.arrow_upward,
                        isSelected: tempSortOrder == 'amount_low',
                        onTap: () {
                          setModalState(() {
                            tempSortOrder = 'amount_low';
                          });
                          setState(() {
                            _sortOrder = 'amount_low';
                          });
                          _applyFilters();
                          Navigator.pop(context);
                        },
                      ),
                    ],
                  ),
                ),
              ],
            ),
          );
        },
      ),
    );
  }

  Widget _buildSortOption({
    required String title,
    required String value,
    required IconData icon,
    bool isSelected = false,
    VoidCallback? onTap,
  }) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(12),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        margin: const EdgeInsets.symmetric(vertical: 4),
        decoration: BoxDecoration(
          color: isSelected
              ? ColorManager.primary.withValues(alpha: 0.1)
              : Colors.transparent,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
            color: isSelected ? ColorManager.primary : ColorManager.lightGrey,
            width: isSelected ? 2 : 1,
          ),
        ),
        child: Row(
          children: [
            Icon(
              icon,
              color: isSelected ? ColorManager.primary : ColorManager.grey,
              size: 20,
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Text(
                title,
                style: TextStyle(
                  fontSize: FontSize.s14,
                  fontWeight: isSelected
                      ? FontWeightManager.semiBold
                      : FontWeightManager.medium,
                  color:
                      isSelected ? ColorManager.primary : ColorManager.darkGrey,
                ),
              ),
            ),
            if (isSelected)
              Icon(
                Icons.check_circle,
                color: ColorManager.primary,
                size: 20,
              ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: ColorManager.lightBlue,
      appBar: AppBar(
        backgroundColor: ColorManager.white,
        elevation: 0,
        leading: IconButton(
          icon: Icon(
            Icons.arrow_back_ios_rounded,
            color: ColorManager.darkPrimary,
          ),
          onPressed: () => Navigator.pop(context),
        ),
        title: Text(
          'Toutes les transactions',
          style: TextStyle(
            color: ColorManager.darkPrimary,
            fontSize: FontSize.s18,
            fontWeight: FontWeightManager.bold,
          ),
        ),
        actions: [
          IconButton(
            icon: Icon(
              Icons.sort_rounded,
              color: ColorManager.primary,
            ),
            onPressed: _showSortBottomSheet,
          ),
          IconButton(
            icon: Icon(
              Icons.filter_list_rounded,
              color: ColorManager.primary,
            ),
            onPressed: _showFilterBottomSheet,
          ),
        ],
      ),
      body: Column(
        children: [
          // Search bar and stats
          Container(
            color: ColorManager.white,
            padding: const EdgeInsets.all(20),
            child: Column(
              children: [
                // Search bar
                Container(
                  decoration: BoxDecoration(
                    color: ColorManager.lightBlue.withValues(alpha: 0.5),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: TextField(
                    controller: _searchController,
                    onChanged: (value) {
                      _applyFilters();
                    },
                    decoration: InputDecoration(
                      hintText: 'Rechercher par numéro...',
                      hintStyle: TextStyle(
                        color: ColorManager.grey,
                        fontSize: FontSize.s14,
                      ),
                      prefixIcon: Icon(
                        Icons.search_rounded,
                        color: ColorManager.grey,
                      ),
                      border: InputBorder.none,
                      contentPadding: const EdgeInsets.symmetric(
                        horizontal: 16,
                        vertical: 14,
                      ),
                    ),
                  ),
                ),

                const SizedBox(height: 16),

                // Stats
                Row(
                  children: [
                    Expanded(
                      child: _buildStatCard(
                        title: 'Total',
                        value: _filteredTransactions.length.toString(),
                        icon: Icons.receipt_long_rounded,
                        color: ColorManager.primary,
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: _buildStatCard(
                        title: 'Montant total',
                        value: NumberFormat.compact(locale: 'fr')
                            .format(_calculateTotalAmount()),
                        icon: Icons.account_balance_wallet_rounded,
                        color: ColorManager.secondary,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),

          // Active filters
          if (_hasActiveFilters()) ...[
            Container(
              height: 50,
              padding: const EdgeInsets.symmetric(horizontal: 20),
              child: ListView(
                scrollDirection: Axis.horizontal,
                children: [
                  if (_selectedPeriodFilter != 'all')
                    _buildFilterChip(
                      label: _getPeriodFilterLabel(),
                      onDeleted: () {
                        setState(() {
                          _selectedPeriodFilter = 'all';
                          _customDateRange = null;
                        });
                        _applyFilters();
                      },
                    ),
                  if (_selectedStatusFilter != 'all')
                    _buildFilterChip(
                      label: _getStatusFilterLabel(),
                      onDeleted: () {
                        setState(() {
                          _selectedStatusFilter = 'all';
                        });
                        _applyFilters();
                      },
                    ),
                  if (_selectedPackageFilter != 'all')
                    _buildFilterChip(
                      label: _selectedPackageFilter.toUpperCase(),
                      onDeleted: () {
                        setState(() {
                          _selectedPackageFilter = 'all';
                        });
                        _applyFilters();
                      },
                    ),
                ],
              ),
            ),
          ],

          // Transactions list
          Expanded(
            child: _filteredTransactions.isEmpty
                ? _buildEmptyState()
                : ListView.builder(
                    padding: const EdgeInsets.all(20),
                    itemCount: _filteredTransactions.length,
                    itemBuilder: (context, index) {
                      return _buildTransactionItem(
                          _filteredTransactions[index]);
                    },
                  ),
          ),
        ],
      ),
    );
  }

  Widget _buildStatCard({
    required String title,
    required String value,
    required IconData icon,
    required Color color,
  }) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            color.withValues(alpha: 0.1),
            color.withValues(alpha: 0.05),
          ],
        ),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: color.withValues(alpha: 0.2),
          width: 1,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(
                icon,
                color: color,
                size: 18,
              ),
              const SizedBox(width: 8),
              Text(
                title,
                style: TextStyle(
                  color: ColorManager.grey,
                  fontSize: FontSize.s12,
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Text(
            value,
            style: TextStyle(
              color: color,
              fontSize: FontSize.s20,
              fontWeight: FontWeightManager.bold,
            ),
          ),
        ],
      ),
    );
  }

  bool _hasActiveFilters() {
    return _selectedPeriodFilter != 'all' ||
        _selectedStatusFilter != 'all' ||
        _selectedPackageFilter != 'all';
  }

  String _getPeriodFilterLabel() {
    switch (_selectedPeriodFilter) {
      case 'today':
        return 'Aujourd\'hui';
      case 'week':
        return 'Cette semaine';
      case 'month':
        return 'Ce mois';
      case 'custom':
        return 'Période personnalisée';
      default:
        return '';
    }
  }

  String _getStatusFilterLabel() {
    switch (_selectedStatusFilter) {
      case 'success':
        return 'Effectuée';
      case 'pending':
        return 'En cours';
      case 'failed':
        return 'Échouée';
      default:
        return '';
    }
  }

  Widget _buildFilterChip({
    required String label,
    required VoidCallback onDeleted,
  }) {
    return Container(
      margin: const EdgeInsets.only(right: 8),
      child: Chip(
        label: Text(
          label,
          style: TextStyle(
            color: ColorManager.white,
            fontSize: FontSize.s12,
          ),
        ),
        backgroundColor: ColorManager.primary,
        deleteIcon: Icon(
          Icons.close,
          color: ColorManager.white,
          size: 16,
        ),
        onDeleted: onDeleted,
      ),
    );
  }

  double _calculateTotalAmount() {
    return _filteredTransactions.fold(0.0, (sum, transaction) {
      return sum + (transaction.amountGnf ?? 0);
    });
  }

  Widget _buildEmptyState() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(
            Icons.search_off_rounded,
            color: ColorManager.grey.withValues(alpha: 0.5),
            size: 80,
          ),
          const SizedBox(height: 16),
          Text(
            'Aucune transaction trouvée',
            style: TextStyle(
              color: ColorManager.darkGrey,
              fontSize: FontSize.s16,
              fontWeight: FontWeightManager.semiBold,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            'Essayez de modifier vos filtres',
            style: TextStyle(
              color: ColorManager.grey,
              fontSize: FontSize.s14,
            ),
          ),
          const SizedBox(height: 24),
          if (_hasActiveFilters())
            TextButton(
              onPressed: () {
                setState(() {
                  _selectedPeriodFilter = 'all';
                  _selectedStatusFilter = 'all';
                  _selectedPackageFilter = 'all';
                  _customDateRange = null;
                  _searchController.clear();
                });
                _applyFilters();
              },
              child: Text(
                'Réinitialiser les filtres',
                style: TextStyle(
                  color: ColorManager.primary,
                  fontWeight: FontWeightManager.semiBold,
                ),
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildTransactionItem(TransactionDto transaction) {
    final displayInfo = _getTransactionDisplay(transaction);
    final amount = transaction.amountGnf ?? 0;
    final isPositive = amount >= 0;

    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      decoration: BoxDecoration(
        color: ColorManager.white,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: ColorManager.grey.withValues(alpha: 0.08),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: InkWell(
        onTap: () => _showTransactionDetails(transaction),
        borderRadius: BorderRadius.circular(16),
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            children: [
              Row(
                children: [
                  Container(
                    width: 48,
                    height: 48,
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                        colors: displayInfo['gradient'] as List<Color>,
                      ),
                      borderRadius: BorderRadius.circular(14),
                    ),
                    child: Icon(
                      displayInfo['icon'] as IconData,
                      color: ColorManager.white,
                      size: 24,
                    ),
                  ),
                  const SizedBox(width: 16),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Expanded(
                              child: Text(
                                displayInfo['type'] as String,
                                style: TextStyle(
                                  color: ColorManager.darkPrimary,
                                  fontSize: FontSize.s15,
                                  fontWeight: FontWeightManager.semiBold,
                                ),
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                            if (transaction.decoderNumber != null) ...[
                              const SizedBox(width: 8),
                              Container(
                                padding: const EdgeInsets.symmetric(
                                    horizontal: 8, vertical: 4),
                                decoration: BoxDecoration(
                                  color: ColorManager.lightBlue
                                      .withValues(alpha: 0.5),
                                  borderRadius: BorderRadius.circular(8),
                                ),
                                child: Text(
                                  transaction.decoderNumber!,
                                  style: TextStyle(
                                    color: ColorManager.darkPrimary,
                                    fontSize: FontSize.s11,
                                    fontWeight: FontWeightManager.medium,
                                  ),
                                ),
                              ),
                            ],
                          ],
                        ),
                        const SizedBox(height: 4),
                        Row(
                          children: [
                            Icon(
                              Icons.access_time,
                              size: 14,
                              color: ColorManager.grey,
                            ),
                            const SizedBox(width: 4),
                            Flexible(
                              child: Text(
                                _getRelativeDate(transaction.transactionDate),
                                style: TextStyle(
                                  color: ColorManager.grey,
                                  fontSize: FontSize.s12,
                                ),
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                            const SizedBox(width: 8),
                            Container(
                              padding: const EdgeInsets.symmetric(
                                  horizontal: 6, vertical: 2),
                              decoration: BoxDecoration(
                                color: _getStatusColor(transaction.status)
                                    .withValues(alpha: 0.1),
                                borderRadius: BorderRadius.circular(10),
                              ),
                              child: Text(
                                _getStatusText(transaction.status),
                                style: TextStyle(
                                  color: _getStatusColor(transaction.status),
                                  fontSize: FontSize.s10,
                                  fontWeight: FontWeightManager.semiBold,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      Text(
                        '${isPositive ? '+' : ''}${NumberFormat('#,##0', 'fr_FR').format(amount)}',
                        style: TextStyle(
                          color: isPositive
                              ? Colors.green.shade600
                              : ColorManager.error,
                          fontSize: FontSize.s16,
                          fontWeight: FontWeightManager.bold,
                        ),
                      ),
                      Text(
                        'GNF',
                        style: TextStyle(
                          color: ColorManager.grey,
                          fontSize: FontSize.s12,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
              if (transaction.languageOptionId != null ||
                  transaction.durationId != null) ...[
                const SizedBox(height: 12),
                const Divider(height: 1),
                const SizedBox(height: 12),
                Row(
                  children: [
                    if (transaction.languageOptionId != null) ...[
                      Icon(
                        Icons.language_rounded,
                        size: 16,
                        color: ColorManager.grey,
                      ),
                      const SizedBox(width: 4),
                      Text(
                        transaction.languageOptionId!,
                        style: TextStyle(
                          color: ColorManager.darkGrey,
                          fontSize: FontSize.s12,
                        ),
                      ),
                    ],
                    if (transaction.languageOptionId != null &&
                        transaction.durationId != null)
                      const SizedBox(width: 16),
                    if (transaction.durationId != null) ...[
                      Icon(
                        Icons.timer_outlined,
                        size: 16,
                        color: ColorManager.grey,
                      ),
                      const SizedBox(width: 4),
                      Text(
                        transaction.durationId!,
                        style: TextStyle(
                          color: ColorManager.darkGrey,
                          fontSize: FontSize.s12,
                        ),
                      ),
                    ],
                  ],
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }

  void _showTransactionDetails(TransactionDto transaction) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) => Container(
        height: MediaQuery.of(context).size.height * 0.7,
        decoration: BoxDecoration(
          color: ColorManager.white,
          borderRadius: const BorderRadius.only(
            topLeft: Radius.circular(24),
            topRight: Radius.circular(24),
          ),
        ),
        child: Column(
          children: [
            Container(
              margin: const EdgeInsets.symmetric(vertical: 12),
              height: 4,
              width: 50,
              decoration: BoxDecoration(
                color: ColorManager.grey.withValues(alpha: 0.3),
                borderRadius: BorderRadius.circular(2),
              ),
            ),
            Expanded(
              child: SingleChildScrollView(
                padding: const EdgeInsets.all(20),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          'Détails de la transaction',
                          style: TextStyle(
                            fontSize: FontSize.s18,
                            fontWeight: FontWeightManager.bold,
                            color: ColorManager.darkPrimary,
                          ),
                        ),
                        IconButton(
                          onPressed: () => Navigator.pop(context),
                          icon: Icon(
                            Icons.close_rounded,
                            color: ColorManager.grey,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 24),
                    _buildDetailRow(
                        'Référence', transaction.referenceNumber ?? 'N/A'),
                    _buildDetailRow(
                        'Décodeur', transaction.decoderNumber ?? 'N/A'),
                    _buildDetailRow('Package',
                        transaction.packageId?.toUpperCase() ?? 'N/A'),
                    _buildDetailRow('Option linguistique',
                        transaction.languageOptionId ?? 'N/A'),
                    _buildDetailRow('Durée', transaction.durationId ?? 'N/A'),
                    _buildDetailRow(
                      'Montant',
                      '${NumberFormat('#,##0', 'fr_FR').format(transaction.amountGnf ?? 0)} GNF',
                    ),
                    _buildDetailRow(
                      'Date',
                      transaction.transactionDate != null
                          ? DateFormat('dd/MM/yyyy à HH:mm')
                              .format(transaction.transactionDate!)
                          : 'N/A',
                    ),
                    _buildDetailRow(
                        'Statut', _getStatusText(transaction.status)),
                    _buildDetailRow('Méthode de paiement',
                        transaction.paymentMethod ?? 'N/A'),

                    const SizedBox(height: 24),

                    // NOUVEAU : Bouton de partage
                    ElevatedButton.icon(
                      onPressed: () {
                        // Créer le message du reçu
                        final displayInfo = _getTransactionDisplay(transaction);
                        final amount = transaction.amountGnf ?? 0;
                        final isPositive = amount >= 0;
                        final formattedAmount =
                            NumberFormat('#,##0', 'fr_FR').format(amount.abs());
                        final dateStr = transaction.transactionDate != null
                            ? DateFormat('dd/MM/yyyy à HH:mm')
                                .format(transaction.transactionDate!)
                            : 'Date inconnue';

                        final message = '''
🧾 REÇU IO REABO

💰 Montant: ${isPositive ? '+' : '-'}$formattedAmount GNF
📦 Type: ${displayInfo['type']}
📅 Date: $dateStr
✅ Statut: ${_getStatusText(transaction.status)}
${transaction.decoderNumber != null ? '📡 Décodeur: ${transaction.decoderNumber}' : ''}
${transaction.referenceNumber != null ? '🔖 Référence: ${transaction.referenceNumber}' : ''}
${transaction.packageId != null ? '📺 Package: ${transaction.packageId!.toUpperCase()}' : ''}

Merci d'utiliser IO REABO! 🙏
''';

                        Share.share(message,
                            subject: 'Reçu de transaction IO REABO');
                      },
                      style: ElevatedButton.styleFrom(
                        backgroundColor: ColorManager.primary,
                        minimumSize: const Size(double.infinity, 50),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                      ),
                      icon:
                          const Icon(Icons.share_rounded, color: Colors.white),
                      label: Text(
                        'Partager le reçu',
                        style: TextStyle(
                          color: Colors.white,
                          fontSize: FontSize.s16,
                          fontWeight: FontWeightManager.semiBold,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildDetailRow(String label, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 12),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(
            label,
            style: TextStyle(
              color: ColorManager.grey,
              fontSize: FontSize.s14,
            ),
          ),
          Text(
            value,
            style: TextStyle(
              color: ColorManager.darkPrimary,
              fontSize: FontSize.s14,
              fontWeight: FontWeightManager.semiBold,
            ),
          ),
        ],
      ),
    );
  }
}
