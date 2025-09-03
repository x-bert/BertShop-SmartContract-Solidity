// SPDX-License-Identifier: GPL-3.0
pragma solidity >=0.7.0 <0.9.0;

contract BertShop {

    address public owner;
    uint256 public purchaseCounter;

    struct Grocery {
        string name;
        uint256 stock;
        uint256 price; // harga per item dalam wei
    }

    enum GroceryType { Milk, Bread, Egg }

    struct Purchase {
        address buyer;
        GroceryType itemType;
        uint256 quantity;
        uint256 totalPaid;
        bool refunded;
    }

    mapping(GroceryType => Grocery) public groceries;
    mapping(uint256 => Purchase) public purchases;

    event ItemAdded(GroceryType indexed item, uint256 stockAdded, uint256 newStock);
    event ItemBought(address indexed buyer, GroceryType indexed item, uint256 quantity, uint256 totalPaid);
    event Refunded(address indexed buyer, uint256 purchaseId, uint256 refundAmount);
    event Withdraw(address indexed owner, uint256 amount);

    modifier onlyOwner() {
        require(msg.sender == owner, "Not the owner");
        _;
    }

    modifier validQuantity(uint256 qty) {
        require(qty > 0, "Quantity must be greater than 0");
        _;
    }

    constructor(uint256 milkStock, uint256 breadStock, uint256 eggStock) {
        owner = msg.sender;

        groceries[GroceryType.Milk] = Grocery("Milk", milkStock, 0.001 ether);
        groceries[GroceryType.Bread] = Grocery("Bread", breadStock, 0.002 ether);
        groceries[GroceryType.Egg] = Grocery("Egg", eggStock, 0.0005 ether);
    }

    function addStock(GroceryType _type, uint256 _amount) external onlyOwner validQuantity(_amount) {
        groceries[_type].stock += _amount;
        emit ItemAdded(_type, _amount, groceries[_type].stock);
    }

    function updatePrice(GroceryType _type, uint256 _newPrice) external onlyOwner {
        require(_newPrice > 0, "Price must be greater than 0");
        groceries[_type].price = _newPrice;
    }

    function buy(GroceryType _type, uint256 _qty) external payable validQuantity(_qty) {
        Grocery storage g = groceries[_type];
        require(g.stock >= _qty, "Not enough stock");

        uint256 totalPrice = g.price * _qty;
        require(msg.value >= totalPrice, "Insufficient payment");

        g.stock -= _qty;
        purchaseCounter++;

        purchases[purchaseCounter] = Purchase(
            msg.sender,
            _type,
            _qty,
            totalPrice,
            false
        );

        // Kembalikan kelebihan bayar
        if (msg.value > totalPrice) {
            payable(msg.sender).transfer(msg.value - totalPrice);
        }

        emit ItemBought(msg.sender, _type, _qty, totalPrice);
    }

    function refund(uint256 _purchaseId) external {
        Purchase storage p = purchases[_purchaseId];
        require(p.buyer == msg.sender, "Not your purchase");
        require(!p.refunded, "Already refunded");

        p.refunded = true;
        payable(msg.sender).transfer(p.totalPaid);

        emit Refunded(msg.sender, _purchaseId, p.totalPaid);
    }

    function withdraw() external onlyOwner {
        uint256 balance = address(this).balance;
        require(balance > 0, "No balance");
        payable(owner).transfer(balance);
        emit Withdraw(owner, balance);
    }

    function getReceipt(uint256 _purchaseId) external view returns (Purchase memory) {
        return purchases[_purchaseId];
    }
}
